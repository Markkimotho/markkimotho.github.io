---
layout: page
permalink: /people/
title: About
description: The person behind the work.
nav: true
nav_order: 7
portfolio_section: people
---

<div class="people-intro">
  <div class="people-intro-copy">
    <p class="people-label">
      <svg width="21" height="25" viewBox="0 0 24 28" aria-hidden="true" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round" fill="none">
        <path d="M12 26Q2 16 3 10C3-1 21-1 21 10Q22 16 12 26Z"/>
        <circle fill="var(--ink-accent)" stroke="none" cx="12" cy="11" r="4"/>
      </svg>
      Mark Tinega · Nairobi, Kenya</p>
    <h2>I build things with code and <span class="pencil-mark">stay curious</span> about what they can make possible.</h2>
    <p>I'm a machine learning engineer and software engineer working across speech, ML infrastructure, and the web. Right now, that includes <a href="https://github.com/semajehq/">Semaje</a>, <a href="https://github.com/kiongahq/">Kionga</a>, and <a href="https://github.com/uzi-org/">Uzi</a>.</p>
    <p>Uzi aims to bring the world to Africa. Its projects focus on inclusive education and making AI accessible through USSD and SMS.</p>
    <p>I write about programming, creativity, and what I learn while building. If something here interests you, I'd be glad to hear from you.</p>
    <div class="people-links" aria-label="Find or contact Mark">
      <a href="mailto:kimothomark93@gmail.com">Email <span aria-hidden="true">↗</span></a>
      <a href="https://github.com/Markkimotho">GitHub <span aria-hidden="true">↗</span></a>
      <a href="https://www.linkedin.com/in/mark-tinega">LinkedIn <span aria-hidden="true">↗</span></a>
      <a href="{{ site.data.socials.custom_social.url }}">{{ site.data.socials.custom_social.title | escape }} <span aria-hidden="true">↗</span></a>
    </div>
  </div>
  {% include people/portrait.liquid %}
</div>

<section class="people-play" aria-labelledby="people-play-heading">
  <p class="people-label">Away from work</p>
  <h2 id="people-play-heading">I also build things just to see what happens.</h2>
  <p>Small games, language experiments, and tools that are useful because they are fun to make. Calculator X now has 17 calculators for everyday decisions; pick one to try. These run in the browser:</p>
  <ul>
    <li><a href="https://hadithi-i2us.onrender.com/">{% include project_sketch.liquid slug="hadithi" %}<span>Hadithi</span><span>Play four tales →</span></a></li>
    <li><a href="https://markkimotho.github.io/rock-paper-scissors-/">{% include project_sketch.liquid slug="rock-paper-scissors" %}<span>Rock Paper Scissors</span><span>Play a match →</span></a></li>
    <li><a href="https://calculator-x-qcvh.onrender.com/">{% include project_sketch.liquid slug="calculator-x" %}<span>Calculator X</span><span>Explore 17 calculators →</span></a></li>
    <li><a href="https://markkimotho.github.io/lisp-interpreter-x/">{% include project_sketch.liquid slug="lisp-interpreter-x" %}<span>Lisp Interpreter X</span><span>Try the REPL →</span></a></li>
    <li><a href="https://markkimotho.github.io/json-parser/">{% include project_sketch.liquid slug="json-workbench" %}<span>JSON Workbench</span><span>Format some JSON →</span></a></li>
    <li><a href="https://markkimotho.github.io/domain-desk/">{% include project_sketch.liquid slug="domain-desk" %}<span>Domain Desk</span><span>Look up a domain →</span></a></li>
    <li><a href="https://markkimotho.github.io/etch_a_sketch/">{% include project_sketch.liquid slug="etch-a-sketch" %}<span>Etch a Sketch</span><span>Draw something →</span></a></li>
    <li>
      <a class="people-play-more" href="{{ '/projects/' | relative_url }}#fun">
        <svg viewBox="0 0 115 70" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
          <path pathLength="1" d="M7 51C36 67 69 48 57 23C48 5 24 28 50 37Q77 45 107 11M85 9L109 9L103 31"/>
        </svg>
        Browse the fun projects →
      </a>
    </li>
  </ul>
</section>

<div class="people-story">
  {% include people/computer.liquid %}
  <div class="story-copy">
  <p class="people-label">Where it started</p>
  <p>Some of my earliest experiments with a computer were a meal-planning menu made in Word and afternoons spent building cities in <em>SimCity</em>. I still like figuring out how a system works, then trying to make one of my own.</p>
  <p>I also spent a few years trying dropshipping. It did not become a successful business, but it taught me resilience. One part I still value is learning how to set up a US LLC and seeing how much legal and payment infrastructure matters when starting a business. I kept what I learned in a <a href="https://markkimotho.github.io/dropshipping-guide/">dropshipping guide</a>.</p>
  <a href="{{ '/about-me/' | relative_url }}">Read the longer story <span aria-hidden="true">→</span></a>
  </div>
</div>
