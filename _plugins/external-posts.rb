require 'cgi'
require 'json'
require 'feedjira'
require 'httparty'
require 'jekyll'
require 'nokogiri'
require 'time'

module ExternalPosts
  class ExternalPostsGenerator < Jekyll::Generator
    safe true
    priority :high
    CachedEntry = Struct.new(:url, :title, :content, :summary, :published)

    def generate(site)
      if site.config['external_sources'] != nil
        site.config['external_sources'].each do |src|
          puts "Fetching external posts from #{src['name']}:"
          if src['rss_url']
            fetch_from_rss(site, src)
          elsif src['posts']
            fetch_from_urls(site, src)
          end
        end
      end
    end

    def fetch_from_rss(site, src)
      entries = read_feed(src)
      if src['name'] == 'substack.com' && site
        entries = substack_entries(site, src, entries)
      elsif !entries
        entries = cached_entries(site&.data&.dig('external_feed_fallbacks', src['name']))
      end

      process_entries(site, src, entries)
    end

    def read_feed(src)
      3.times do |attempt|
        response = HTTParty.get(src['rss_url'], timeout: 15, headers: {
          'User-Agent' => 'MarkTinegaPortfolio/1.0 (+https://markkimotho.github.io/)',
          'Accept' => 'application/rss+xml, application/atom+xml, application/xml'
        })
        raise "HTTP #{response.code}" unless response.code == 200

        entries = Feedjira.parse(response.body.to_s).entries
        raise 'Empty feed' if entries.empty? && src['name'] == 'substack.com'

        return entries
      rescue StandardError => e
        Jekyll.logger.warn 'External posts:', "#{src['name']} feed attempt #{attempt + 1}/3 failed: #{e.message}"
        sleep(attempt + 1) if attempt < 2
      end
      nil
    end

    def cached_entries(posts)
      Array(posts).map do |post|
        CachedEntry.new(post['url'], post['title'], nil, post['summary'], Time.iso8601(post['published']))
      end
    end

    # Some GitHub runners receive 403 from Substack. The public RSS mirror
    # returns only the latest ten items, so preserve older links by URL.
    def mirrored_entries(src)
      url = "https://api.rss2json.com/v1/api.json?rss_url=#{CGI.escape(src['rss_url'])}"
      response = HTTParty.get(url, timeout: 15)
      raise "HTTP #{response.code}" unless response.code == 200

      feed = JSON.parse(response.body)
      raise 'Unexpected publication' unless feed.dig('feed', 'url') == src['rss_url']

      feed.fetch('items').map do |item|
        CachedEntry.new(item['link'], item['title'], nil, item['description'], Time.strptime(item['pubDate'] + ' UTC', '%F %T %Z'))
      end
    rescue StandardError => e
      Jekyll.logger.warn 'External posts:', "RSS mirror unavailable: #{e.message}"
      []
    end

    def substack_entries(site, src, entries)
      source = 'RSS'
      fresh = substack_metadata(Array(entries), src)
      if fresh.empty? && src['rss2json_fallback']
        source = 'RSS2JSON'
        fresh = substack_metadata(mirrored_entries(src), src)
      end
      if fresh.empty?
        Jekyll.logger.warn 'External posts:', 'No usable Substack updates. Keeping the previous archive.'
        puts '::warning::Using cached Substack posts.' if ENV['GITHUB_ACTIONS'] && Jekyll.env == 'production'
      else
        Jekyll.logger.info 'External posts:', "Imported #{fresh.size} Substack articles from #{source}."
      end

      previous = site.data['substack'] || site.data.dig('external_feed_fallbacks', src['name'])
      archive = (fresh + Array(previous)).uniq { |post| post['url'] }
      archive.reject! { |post| Array(src['exclude_urls']).include?(post['url']) }
      site.data['substack'] = archive.sort_by { |post| post['published'] }.reverse
      cached_entries(site.data['substack'])
    end

    # Only publish plain metadata and canonical article links. Never render
    # remote article HTML as a Jekyll template.
    def substack_metadata(entries, src)
      publication = URI(src['rss_url']).origin
      entries.filter_map do |entry|
        url = entry.url.to_s.split(/[?#]/).first.to_s.delete_suffix('/')
        next unless url.match?(%r{\A#{Regexp.escape(publication)}/p/[a-zA-Z0-9_-]+\z})
        next if Array(src['exclude_urls']).include?(url) || !entry.published

        title = Nokogiri::HTML.fragment(entry.title.to_s).text.strip
        next if title.empty?

        {
          'url' => url, 'title' => title, 'published' => entry.published.utc.iso8601,
          'summary' => Nokogiri::HTML.fragment(entry.summary.to_s).text.strip
        }
      end
    end

    def process_entries(site, src, entries)
      entries.each do |e|
        next if Array(src['exclude_urls']).include?(e.url)

        puts "...fetching #{e.url}"
        create_document(site, src['name'], e.url, {
          title: e.title,
          content: e.content,
          summary: e.summary,
          published: e.published
        })
      end
    end

    def create_document(site, source_name, url, content)
      # check if title is composed only of whitespace or foreign characters
      if content[:title].gsub(/[^\w]/, '').strip.empty?
        # use the source name and last url segment as fallback
        slug = "#{source_name.downcase.strip.gsub(' ', '-').gsub(/[^\w-]/, '')}-#{url.split('/').last}"
      else
        # parse title from the post or use the source name and last url segment as fallback
        slug = content[:title].downcase.strip.gsub(' ', '-').gsub(/[^\w-]/, '')
        slug = "#{source_name.downcase.strip.gsub(' ', '-').gsub(/[^\w-]/, '')}-#{url.split('/').last}" if slug.empty?
      end

      path = site.in_source_dir("_posts/#{slug}.md")
      doc = Jekyll::Document.new(
        path, { :site => site, :collection => site.collections['posts'] }
      )
      doc.data['external_source'] = source_name
      doc.data['title'] = content[:title]
      doc.data['feed_content'] = content[:content]
      doc.data['description'] = content[:summary]
      doc.data['date'] = content[:published]
      doc.data['redirect'] = url
      if source_name == 'substack.com'
        doc.data['tags'] = ['Substack']
        doc.data['layout'] = 'external'
        doc.data['sitemap'] = false
      end
      doc.content = content[:content].to_s
      site.collections['posts'].docs << doc
    end

    def fetch_from_urls(site, src)
      src['posts'].each do |post|
        next if Array(src['exclude_urls']).include?(post['url'])

        puts "...fetching #{post['url']}"
        content = fetch_content_from_url(post['url'])
        content[:published] = parse_published_date(post['published_date'])
        create_document(site, src['name'], post['url'], content)
      end
    end

    def parse_published_date(published_date)
      case published_date
      when String
        Time.parse(published_date).utc
      when Date
        published_date.to_time.utc
      else
        raise "Invalid date format for #{published_date}"
      end
    end

    def fetch_content_from_url(url)
      html = HTTParty.get(url).body
      parsed_html = Nokogiri::HTML(html)

      title = parsed_html.at('head title')&.text.strip || ''
      description = parsed_html.at('head meta[name="description"]')&.attr('content')
      description ||= parsed_html.at('head meta[name="og:description"]')&.attr('content')
      description ||= parsed_html.at('head meta[property="og:description"]')&.attr('content')

      body_content = parsed_html.search('p').map { |e| e.text }
      body_content = body_content.join() || ''

      {
        title: title,
        content: body_content,
        summary: description
        # Note: The published date is now added in the fetch_from_urls method.
      }
    end

  end
end
