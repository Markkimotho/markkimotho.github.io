require 'minitest/autorun'
require_relative '../bin/refresh_repositories'

class RepositoryActivityTest < Minitest::Test
  NOW = Time.utc(2026, 1, 10, 12)

  def entry(repo, counts, visibility: 'PUBLIC')
    nodes = counts.map do |age, commits|
      { 'occurredAt' => (NOW - age * 86_400).iso8601, 'commitCount' => commits }
    end
    { 'repository' => { 'nameWithOwner' => repo, 'visibility' => visibility }, 'contributions' => { 'nodes' => nodes } }
  end

  def test_only_recent_public_contributions_count_and_ties_favor_more_days_then_recency
    rows = [
      entry('org/private', { 0 => 1000 }, visibility: 'PRIVATE'),
      entry('org/old', { 30 => 100 }),
      entry('org/new', { 0 => 10, 30 => 10 }),
      entry('org/often', { 5 => 5, 29 => 5 }),
      entry('org/yesterday', { 1 => 10 }),
      *%w[d b c a].map { |name| entry("org/#{name}", { 1 => 1 }) }
    ]
    data = RepositoryActivity.snapshot(now: NOW) do |from, to|
      assert_equal Time.utc(2025, 12, 12), from
      assert_equal NOW, to
      rows
    end
    assert_equal 30, data[:window_days]
    assert_equal %w[org/often org/new org/yesterday org/a org/b org/c], data[:repositories].map { |r| r[:repository] }
    assert_equal 2, data[:repositories].first[:days]
    tomorrow = RepositoryActivity.snapshot(now: NOW + 86_400) { rows }
    assert_equal 'org/new', tomorrow[:repositories].first[:repository]
  end

  def test_quiet_month_expands_without_double_counting
    requests = []
    data = RepositoryActivity.snapshot(now: NOW) do |from, to|
      requests << [from, to]
      if requests.size == 1
        [entry('org/a', { 29 => 3 })]
      else
        [entry('org/a', { 30 => 2, 29 => 3 }), *%w[b c d e f].map { |name| entry("org/#{name}", { 89 => 1 }) }]
      end
    end
    assert_equal 90, data[:window_days]
    assert_equal requests.first.first - 1, requests.last.last
    assert_equal 5, data[:repositories].first[:commits]
    assert_equal 2, data[:repositories].first[:days]
  end

  def test_incomplete_results_do_not_replace_a_good_snapshot
    assert_raises(RuntimeError) { RepositoryActivity.snapshot(now: NOW) { [] } }
  end
end
