# Check the final Pages output after stylesheet trimming and fingerprinting.
require 'digest'
require 'nokogiri'

Dir.chdir(ARGV.fetch(0, '_site')) do
  routes = %w[/ /projects/ /blog/ /repositories/ /cv/ /people/]
  styles = %w[bootstrap.min.css main.css].map do |file|
    path = "assets/css/#{file}"
    "/#{path}?v=#{Digest::SHA256.file(path).hexdigest[0, 16]}"
  end

  checked = 0
  (Dir['**/index.html'] + ['404.html']).each do |file|
    doc = Nokogiri::HTML(File.read(file))
    next if doc.at_css('meta[http-equiv="refresh"]') || file.start_with?('_pages/', 'assets/')

    nav = doc.css('#navbarNav a.nav-link')
    abort "Unexpected navigation in #{file}" unless nav.map { |a| a['href'] } == routes
    abort "Missing mobile menu on #{file}" unless doc.at_css('button[aria-controls="navbarNav"][aria-expanded="false"]')
    links = doc.css('link[rel="stylesheet"]').map { |link| link['href'] }
    abort "Stale CSS on #{file}" unless (styles - links).empty?
    checked += 1
  end

  cv = Nokogiri::HTML(File.read('cv/index.html'))
  abort 'Missing CV navigation' unless cv.at_css('#navbarNav a[href="/cv/"][aria-current="page"]')
  cv.css('.cv-sections a').each do |link|
    abort "Missing CV section #{link['href']}" unless cv.at_css(link['href'])
  end
  puts "Verified navigation and stylesheet versions on #{checked} pages."
end
