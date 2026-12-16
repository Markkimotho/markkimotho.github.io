# Smoke test the generated site, including the archive used by the next build.
require 'json'
require 'nokogiri'

Dir.chdir(ARGV.fetch(0, '_site')) do
  posts = JSON.parse(File.read('substack.json'))
  urls = posts.map { |post| post.fetch('url') }
  abort 'Missing or duplicated Substack articles' if urls.empty? || urls.uniq != urls

  archive = Nokogiri::HTML(File.read('blog/tag/substack/index.html'))
  links = archive.css('a.post-link').map { |link| link['href'] }
  abort 'Substack archive does not match imported posts' unless links.sort == urls.sort

  home = Nokogiri::HTML(File.read('index.html'))
  recent = home.css('.writing-columns > div:first-child .writing-link').map { |link| link['href'] }
  abort 'Homepage is missing recent Substack articles' unless recent == urls.first(3)

  puts "Verified #{urls.size} archived Substack links and #{recent.size} homepage links."
end
