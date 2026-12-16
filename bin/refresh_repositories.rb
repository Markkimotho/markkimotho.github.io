# Refresh the statically rendered cards from the profile's GitHub contribution calendar.
require 'date'
require 'json'
require 'open3'
require 'time'
require 'yaml'

module RepositoryActivity
  LIMIT = 6
  QUERY = <<~GRAPHQL
    query($login: String!, $from: DateTime!, $to: DateTime!) {
      user(login: $login) {
        contributionsCollection(from: $from, to: $to) {
          commitContributionsByRepository(maxRepositories: 100) {
            repository { nameWithOwner visibility description }
            contributions(first: 100) { nodes { occurredAt commitCount } }
          }
        }
      }
    }
  GRAPHQL

  def self.contributions(login, from, to)
    output, status = Open3.capture2('gh', 'api', 'graphql', '-f', "query=#{QUERY}",
                                   '-f', "login=#{login}", '-f', "from=#{from.iso8601}", '-f', "to=#{to.iso8601}")
    raise 'GitHub contribution request failed' unless status.success?

    JSON.parse(output).fetch('data').fetch('user').fetch('contributionsCollection').fetch('commitContributionsByRepository')
  end

  def self.snapshot(now: Time.now.utc)
    today = now.to_date
    totals = {}
    # GitHub groups commits by day. Keep each request under 100 days and
    # extend backwards only when the most recent period has fewer than six.
    to = now
    [30, 90, 180, 270, 365].each do |window|
      from = Time.utc(today.year, today.month, today.day) - (window - 1) * 86_400
      yield(from, to).each do |entry|
        repo = entry.fetch('repository')
        next unless repo.fetch('visibility') == 'PUBLIC'

        name = repo.fetch('nameWithOwner')
        entry.fetch('contributions').fetch('nodes').each do |node|
          date = Date.iso8601(node.fetch('occurredAt'))
          count = node.fetch('commitCount')
          next unless date.between?(from.to_date, to.to_date) && count.positive?

          row = totals[name] ||= { repository: name, description: repo['description'], commits: 0, dates: {} }
          row[:commits] += count
          row[:dates][date] = true
        end
      end
      to = from - 1
      next if totals.size < LIMIT

      ranked = totals.values.sort_by do |row|
        [-row[:commits], -row[:dates].size, -row[:dates].keys.max.jd, row[:repository].downcase]
      end
      cards = ranked.first(LIMIT).map do |row|
        row.except(:dates).merge(days: row[:dates].size)
      end
      return { as_of: today.iso8601, window_days: window, repositories: cards }
    end
    raise 'Fewer than six public repositories with commits in the past year'
  end
end

if $PROGRAM_NAME == __FILE__
  login = YAML.safe_load_file('_data/repositories.yml').fetch('github_users').first
  activity = RepositoryActivity.snapshot { |from, to| RepositoryActivity.contributions(login, from, to) }
  File.write('_data/repository_activity.json', JSON.pretty_generate(activity) + "\n")
  puts "Ranked six public repositories from GitHub over #{activity[:window_days]} days ending #{activity[:as_of]}."
end
