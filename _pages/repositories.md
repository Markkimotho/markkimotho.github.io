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

<section class="repository-group" aria-labelledby="most-active">
  <div class="project-group-heading">
    <h2 id="most-active">Most active</h2>
    <span>{{ repos.activity_period }}</span>
  </div>
  <div class="active-repo-grid">
  {% for repo in repos.most_active %}
    {% include repository/active.liquid repo=repo %}
  {% endfor %}
  </div>
</section>

<section class="repository-group" aria-labelledby="selected-repositories">
  <div class="project-group-heading">
    <h2 id="selected-repositories">{{ repos.github_repos.size }} more repositories</h2>
  </div>
  <div class="github-repository-grid">
  {% for repo in repos.github_repos %}
    {% include repository/repo.liquid repository=repo %}
  {% endfor %}
  </div>
</section>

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

Browse [all my repositories on GitHub](https://github.com/Markkimotho?tab=repositories) or read the [project notes]({{ '/projects/' | relative_url }}).
