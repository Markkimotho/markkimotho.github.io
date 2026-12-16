# PurgeCSS changes the CSS after Jekyll renders the pages. Version the final
# bytes so a previously cached stylesheet cannot supply different breakpoints.
require 'digest'

Dir.chdir(ARGV.fetch(0, '_site')) do
  versions = (Dir['assets/css/*.css'] + ['assets/js/search-data.js']).to_h do |file|
    ["/#{file}", Digest::SHA256.file(file).hexdigest[0, 16]]
  end
  Dir.glob('**/*.html').each do |file|
    html = File.read(file)
    next unless html.gsub!(%r{((?:href|src)=")(/assets/(?:css/[^"?]+\.css|js/search-data\.js))(?:\?[^"]*)?"}) do
      prefix, path = Regexp.last_match.captures
      %(#{prefix}#{path}?v=#{versions.fetch(path)}")
    end

    File.write(file, html)
  end
end
