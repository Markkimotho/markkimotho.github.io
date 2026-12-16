require 'minitest/autorun'
require_relative '../_plugins/external-posts'

class ExternalPostsTest < Minitest::Test
  Response = Struct.new(:code, :body, :headers)
  SOURCE = { 'name' => 'substack.com', 'rss_url' => 'https://example.com/feed' }.freeze

  def setup
    @generator = ExternalPosts::ExternalPostsGenerator.new
  end

  def with_method(object, name, replacement)
    original = object.method(name)
    object.singleton_class.define_method(name, &replacement)
    yield
  ensure
    object.singleton_class.define_method(name, original)
  end

  def test_valid_feed_is_processed
    xml = '<rss version="2.0"><channel><title>Posts</title><item><title>One</title><link>https://example.com/one</link></item></channel></rss>'
    response = Response.new(200, xml, { 'content-type' => 'application/rss+xml' })
    entries = nil

    with_method(HTTParty, :get, ->(*_args) { response }) do
      with_method(@generator, :process_entries, ->(_site, _src, parsed_entries) { entries = parsed_entries }) do
        @generator.fetch_from_rss(nil, SOURCE)
      end
    end

    assert_equal 1, entries.length
    assert_equal 'One', entries.first.title
  end

  def test_non_feed_response_is_retried_without_failing_the_build
    response = Response.new(200, '<html>Temporarily unavailable</html>', { 'content-type' => 'text/html' })
    attempts = 0

    with_method(HTTParty, :get, ->(*_args) { attempts += 1; response }) do
      with_method(@generator, :sleep, ->(_seconds) {}) do
        @generator.fetch_from_rss(nil, SOURCE)
      end
    end

    assert_equal 3, attempts
  end

  def test_http_error_is_retried_without_failing_the_build
    response = Response.new(503, 'Unavailable', { 'content-type' => 'text/plain' })
    attempts = 0

    with_method(HTTParty, :get, ->(*_args) { attempts += 1; response }) do
      with_method(@generator, :sleep, ->(_seconds) {}) do
        @generator.fetch_from_rss(nil, SOURCE)
      end
    end

    assert_equal 3, attempts
  end

  def test_cached_posts_are_used_when_feed_is_blocked
    response = Response.new(403, '<html>Forbidden</html>', { 'content-type' => 'text/html' })
    cached_post = {
      'url' => 'https://example.com/one', 'title' => 'One',
      'published' => '2026-03-30T11:01:57Z', 'summary' => 'A short description'
    }
    site = Struct.new(:data).new({ 'external_feed_fallbacks' => { 'substack.com' => [cached_post] } })
    entries = nil

    with_method(HTTParty, :get, ->(*_args) { response }) do
      with_method(@generator, :sleep, ->(_seconds) {}) do
        with_method(@generator, :process_entries, ->(_site, _src, cached_entries) { entries = cached_entries }) do
          @generator.fetch_from_rss(site, SOURCE)
        end
      end
    end

    assert_equal 1, entries.length
    assert_equal 'One', entries.first.title
    assert_equal Time.utc(2026, 3, 30, 11, 1, 57), entries.first.published
  end

  def test_mirror_refreshes_archive_when_substack_blocks_the_runner
    src = SOURCE.merge('rss2json_fallback' => true, 'exclude_urls' => ['https://example.com/p/chat'])
    old = { 'url' => 'https://example.com/p/old', 'title' => 'Old', 'published' => '2025-01-01T00:00:00Z' }
    site = Struct.new(:data).new({ 'substack' => [old] })
    item = { 'title' => 'New', 'link' => 'https://example.com/p/new?ref=feed', 'pubDate' => '2026-05-01 12:00:00',
             'description' => '<p>Summary</p>' }
    items = [item, item, item.merge('link' => 'https://example.com/p/chat/'), item.merge('link' => 'https://other.example/p/bad')]
    mirror = { 'feed' => { 'url' => src['rss_url'] }, 'items' => items }
    request = lambda do |url, **_options|
      url == src['rss_url'] ? Response.new(403, '', {}) : Response.new(200, mirror.to_json, {})
    end

    with_method(HTTParty, :get, request) do
      with_method(@generator, :sleep, ->(_seconds) {}) do
        with_method(@generator, :process_entries, ->(_site, _src, entries) { entries }) do
          entries = @generator.fetch_from_rss(site, src)
          assert_equal ['New', 'Old'], entries.map(&:title)
          assert_equal 'Summary', entries.first.summary
          assert_equal Time.utc(2026, 5, 1, 12), entries.first.published
          assert_equal 'https://example.com/p/new', site.data['substack'].first['url']
        end
      end
    end
  end

  def test_live_update_survives_a_later_outage
    src = SOURCE.merge('rss2json_fallback' => true)
    site = Struct.new(:data).new({})
    entry = ExternalPosts::ExternalPostsGenerator::CachedEntry.new('https://example.com/p/test', 'One', nil, nil, Time.utc(2026))
    @generator.substack_entries(site, src, [entry])
    entry.title = 'Updated'
    @generator.substack_entries(site, src, [entry])

    with_method(@generator, :mirrored_entries, ->(_src) { [] }) do
      assert_equal ['Updated'], @generator.substack_entries(site, src, nil).map(&:title)
    end
  end
end
