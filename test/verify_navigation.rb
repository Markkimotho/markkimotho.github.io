# Check the final Pages output after stylesheet trimming and fingerprinting.
require 'digest'
require 'json'
require 'nokogiri'

Dir.chdir(ARGV.fetch(0, '_site')) do
  routes = %w[/ /projects/ /blog/ /repositories/ /cv/ /people/]
  styles = %w[bootstrap.min.css main.css].map do |file|
    path = "assets/css/#{file}"
    "/#{path}?v=#{Digest::SHA256.file(path).hexdigest[0, 16]}"
  end

  # PurgeCSS previously stripped the selectors that changed the icon after a click.
  css = File.read('assets/css/main.css')
  %w[theme-thumb theme-moon theme-sun].each do |part|
    abort "Missing dark mode style for #{part}" unless css.match?(/\[data-theme=["']?dark["']?\][^{}]*\.#{part}\b/)
  end

  checked = 0
  (Dir['**/index.html'] + ['404.html']).each do |file|
    doc = Nokogiri::HTML(File.read(file))
    next if doc.at_css('meta[http-equiv="refresh"]') || file.start_with?('_pages/', 'assets/')

    nav = doc.css('#navbarNav a.nav-link')
    abort "Unexpected navigation in #{file}" unless nav.map { |a| a['href'] } == routes
    abort "Missing mobile menu on #{file}" unless doc.at_css('button[aria-controls="navbarNav"][aria-expanded="false"]')
    switch = doc.at_css('#navbar button#light-toggle[role="switch"]')
    abort "Missing theme switch in #{file}" unless switch&.at_css('.theme-sun') && switch.at_css('.theme-moon')
    abort "Theme switch hidden inside menu in #{file}" if doc.at_css('#navbarNav #light-toggle')
    links = doc.css('link[rel="stylesheet"]').map { |link| link['href'] }
    abort "Stale CSS on #{file}" unless (styles - links).empty?
    first_style = doc.at_css('head link[rel="stylesheet"]')
    early_theme = first_style.xpath('preceding-sibling::script').any? { |script| script.text.include?('renderTheme(readThemeSetting())') }
    abort "Theme loaded after stylesheets in #{file}" unless early_theme
    abort "Missing illustration in #{file}" unless doc.at_css('.portrait-loop, .paper-plane, .header-sketch')
    checked += 1
  end

  writing = ['blog/index.html'] + Dir['blog/page/*/index.html'].sort_by { |file| file.split('/')[2].to_i }
  if writing.size > 1
    paths = writing.map { |file| "/#{file.delete_suffix('index.html')}" }
    writing.each_with_index do |file, index|
      pager = Nokogiri::HTML(File.read(file)).at_css('.sketch-pager')
      abort "Missing current page in #{file}" unless pager&.at_css('[aria-current="page"]')&.text&.strip == (index + 1).to_s
      previous = index.zero? ? nil : paths[index - 1]
      abort "Wrong Previous link in #{file}" unless pager.at_css('[rel="prev"]')&.[]('href') == previous
      abort "Wrong Next link in #{file}" unless pager.at_css('[rel="next"]')&.[]('href') == paths[index + 1]
    end
  end

  repos = Nokogiri::HTML(File.read('repositories/index.html'))
  sections = repos.css('.repository-group').map { |section| section['aria-labelledby'] }
  abort 'Unexpected repository section order' unless sections == %w[github-overview most-active selected-repositories]
  snapshot = JSON.parse(File.read('repository-activity.json'))
  expected = snapshot.fetch('repositories').map { |repo| "https://github.com/#{repo.fetch('repository')}" }
  featured = repos.css('a.active-repo').map { |link| link['href'] }
  abort 'Incorrect featured repositories' unless featured.size == 6 && featured == expected
  links = featured + repos.css('.github-repository-grid a').map { |link| link['href'] }
  abort 'Duplicate repository cards' unless links.map(&:downcase).uniq.size == links.size

  cv = Nokogiri::HTML(File.read('cv/index.html'))
  abort 'Missing CV navigation' unless cv.at_css('#navbarNav a[href="/cv/"][aria-current="page"]')
  cv.css('.cv-sections a').each do |link|
    abort "Missing CV section #{link['href']}" unless cv.at_css(link['href'])
  end
  puts "Verified navigation, theme initialization, sketches and stylesheet versions on #{checked} pages."
end
