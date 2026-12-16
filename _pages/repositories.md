---
layout: page
permalink: /repositories/
title: Repositories
description: The public repositories I’ve worked on most, ranked by my GitHub commits.
nav: true
nav_order: 4
portfolio_section: repositories
---

{% assign repos = site.data.repositories %}
{% assign activity = site.data.repository_activity %}

<section class="repository-group" aria-labelledby="github-overview">
  <div class="project-group-heading">
    <h2 id="github-overview">GitHub activity</h2>
  </div>
  <div class="github-overview">
  {% for user in repos.github_users %}
    {% include repository/repo_user.liquid username=user %}
  {% endfor %}
  </div>
</section>

<section class="repository-group" aria-labelledby="most-active">
  <div class="project-group-heading">
    <h2 id="most-active">Most active</h2>
    <span>{{ activity.window_days }} days ending {{ activity.as_of | date: "%b %-d, %Y" }}</span>
  </div>
  <div class="active-repo-grid">
  {% for repo in activity.repositories %}
    {% include repository/active.liquid repo=repo %}
  {% endfor %}
  </div>
</section>

{% assign featured = activity.repositories | map: 'repository' | join: '|' | downcase | split: '|' %}
{% assign remaining_count = 0 %}
{% capture remaining_cards %}
{% for repo in repos.github_repos %}
{% assign key = repo | downcase %}
{% unless featured contains key %}
{% assign remaining_count = remaining_count | plus: 1 %}
{% include repository/repo.liquid repository=repo %}
{% endunless %}
{% endfor %}
{% endcapture %}

<section class="repository-group" aria-labelledby="selected-repositories">
  <div class="project-group-heading">
    <h2 id="selected-repositories">{{ remaining_count }} more repositories</h2>
  </div>
  <div class="github-repository-grid">
    {{ remaining_cards }}
  </div>
</section>

Browse [all my repositories on GitHub](https://github.com/Markkimotho?tab=repositories) or read the [project notes]({{ '/projects/' | relative_url }}).
