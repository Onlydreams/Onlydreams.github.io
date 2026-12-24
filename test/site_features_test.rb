# frozen_string_literal: true

require "minitest/autorun"
require "date"
require "json"
require "liquid"
require "open3"
require "tmpdir"
require "yaml"

require_relative "../.github/scripts/indexnow"
require_relative "../bin/ruby_version_compatible"

class SiteFeaturesTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  SITE = File.join(ROOT, "_site")

  def read_site(path)
    File.read(File.join(SITE, path))
  end

  def read_scss_sources
    scss_paths = [File.join(ROOT, "assets/main.scss")]
    scss_paths.concat(Dir[File.join(ROOT, "_sass/**/*.scss")].sort)

    scss_paths.map { |path| File.read(path) }.join("\n")
  end

  def test_category_index_lists_existing_categories_and_posts
    html = read_site("categories/index.html")

    assert_includes html, "分类"
    assert_includes html, "开发工具"
    assert_includes html, "网络与代理"
    assert_includes html, "/posts/macos-claude-deepseek/"
    assert_includes html, "/posts/auto-proxy-setup/"
  end

  def test_tag_index_lists_existing_tags_and_posts
    html = read_site("tags/index.html")

    assert_includes html, "标签"
    assert_includes html, "claude"
    assert_includes html, "proxy"
    assert_includes html, "/posts/macos-claude-deepseek/"
    assert_includes html, "/posts/auto-proxy-setup/"
  end

  def test_series_page_lists_configured_series_and_posts
    html = read_site("series/index.html")
    styles = read_scss_sources

    assert_includes html, "专题"
    assert_includes html, "AI Agent 工作流"
    assert_includes html, "网络与代理排障"
    assert_includes html, "macOS 开发工具链"
    assert_includes html, "/posts/skillshare-guide/"
    assert_includes html, "/posts/auto-proxy-setup/"
    assert_includes html, "/posts/macos-claude-deepseek/"
    assert_includes html, "/posts/worldcup-predictor-agent-skill/"
    assert_includes html, 'class="series-post-tags"'
    assert_includes styles, ".series-page"
    assert_includes styles, ".series-section"
    assert_includes styles, ".series-post-tags"

    ai_agent_index = html.index("AI Agent 工作流")
    network_proxy_index = html.index("网络与代理排障")
    macos_tooling_index = html.index("macOS 开发工具链")
    assert_operator ai_agent_index, :<, network_proxy_index
    assert_operator network_proxy_index, :<, macos_tooling_index

    skillshare_index = html.index("/posts/skillshare-guide/", ai_agent_index)
    agents_index = html.index("/posts/global-agents-context/", ai_agent_index)
    cross_machine_index = html.index("/posts/github-skillshare-cross-machine-sync/", ai_agent_index)
    codex_index = html.index("/posts/codex-desktop-gpu-rendering-bug/", ai_agent_index)
    worldcup_index = html.index("/posts/worldcup-predictor-agent-skill/", ai_agent_index)
    assert_operator skillshare_index, :<, agents_index
    assert_operator agents_index, :<, cross_machine_index
    assert_operator cross_machine_index, :<, codex_index
    assert_operator codex_index, :<, worldcup_index

    homebrew_index = html.index("/posts/macos-homebrew-acceleration/", network_proxy_index)
    git_proxy_index = html.index("/posts/auto-proxy-setup/", network_proxy_index)
    clash_index = html.index("/posts/clash-verge-github-node-speed-test/", network_proxy_index)
    diagnosis_index = html.index("/posts/ai-network-diagnosis-optimization-prompt/", network_proxy_index)
    assert_operator homebrew_index, :<, git_proxy_index
    assert_operator git_proxy_index, :<, clash_index
    assert_operator clash_index, :<, diagnosis_index
  end

  def test_status_page_groups_posts_by_status
    html = read_site("status/index.html")
    styles = read_scss_sources

    assert_includes html, "文章状态"
    assert_includes html, "当前可用"
    assert_includes html, "待复核"
    assert_includes html, "/posts/global-agents-context/"
    assert_includes html, "/posts/github-skillshare-cross-machine-sync/"
    assert_includes html, "/posts/worldcup-predictor-agent-skill/"
    assert_includes html, "/posts/macos-homebrew-acceleration/"
    assert_includes html, "USTC 镜像的连通性、Git 协议和远端提交已核验，但尚未重新完成一次 brew update"
    assert_includes html, 'class="status-post-list"'
    assert_includes html, 'class="status-post-risk"'
    assert_includes styles, ".status-page"
    assert_includes styles, ".status-section"
    assert_includes styles, ".status-post-risk"

    current_status_section = html[/<section class="status-section" id="status-当前可用">.*?<\/section>/m]
    needs_review_section = html[/<section class="status-section" id="status-待复核">.*?<\/section>/m]
    refute_nil current_status_section
    refute_nil needs_review_section
    assert_includes current_status_section, "Windows / Codex / GLOBAL_AGENTS.md v2.5"
    assert_includes current_status_section, "/posts/global-agents-context/"
    assert_includes current_status_section, "/posts/github-skillshare-cross-machine-sync/"
    assert_includes current_status_section, "/posts/worldcup-predictor-agent-skill/"
    refute_includes current_status_section, "/posts/macos-homebrew-acceleration/"
    refute_includes current_status_section, "/posts/macos-claude-deepseek/"
    assert_includes needs_review_section, "/posts/macos-claude-deepseek/"
    assert_includes needs_review_section, "/posts/codex-desktop-gpu-rendering-bug/"
    assert_includes needs_review_section, "/posts/macos-homebrew-acceleration/"
    refute_includes needs_review_section, "/posts/global-agents-context/"
    refute_includes needs_review_section, "/posts/github-skillshare-cross-machine-sync/"
    assert_operator html.index('id="status-当前可用"'), :<, html.index('id="status-待复核"')
  end

  def test_site_navigation_links_to_series_page
    html = read_site("index.html")

    assert_includes html, 'href="/series/"'
    assert_includes html, ">专题</a>"
    assert_includes html, 'href="/en/"'
    assert_includes html, ">English Articles</a>"
  end

  def test_english_landing_lists_only_selected_english_articles
    html = read_site("en/index.html")

    assert_includes html, '<html lang="en">'
    assert_includes html, "Selected English editions of original Chinese articles"
    assert_includes html, "Latest English articles"
    assert_equal 9, html.scan(%r{href="/en/posts/[^"]+/"}).size

    [
      "/en/posts/skillshare-guide/",
      "/en/posts/global-agents-context/",
      "/en/posts/github-skillshare-cross-machine-sync/",
      "/en/posts/agent-skills-after-model-upgrade/",
      "/en/posts/worldcup-predictor-skill-development-retrospective/",
      "/en/posts/microsoft-edge-blank-pages-renderer-state-repair/",
      "/en/posts/deepseek-harness-vs-claude-code-v4/",
      "/en/posts/deepseek-harness-low-high-session-log-analysis/",
      "/en/posts/windows-usb-port-reset-failed-startup-chime/"
    ].each do |url|
      assert_includes html, %(href="#{url}")
    end

    assert_includes html, "Skip to main content"
    assert_includes html, 'aria-label="Main navigation"'
    assert_includes html, 'href="/" lang="zh-CN">中文</a>'
    assert_includes html, "Technical notes on developer tooling, AI agents"
    refute_includes html, "技术笔记与个人博客，记录开发工具配置、效率提升技巧"
    refute_includes html, "按主题探索"
  end

  def test_translated_articles_render_language_links_and_localized_chrome
    chinese_html = read_site("posts/agent-skills-after-model-upgrade/index.html")
    english_html = read_site("en/posts/agent-skills-after-model-upgrade/index.html")
    english_url = "https://www.dayjia.com/en/posts/agent-skills-after-model-upgrade/"
    chinese_url = "https://www.dayjia.com/posts/agent-skills-after-model-upgrade/"

    assert_includes chinese_html, %(hreflang="en" href="#{english_url}")
    assert_includes chinese_html, 'href="/en/posts/agent-skills-after-model-upgrade/" lang="en">Read in English</a>'

    assert_includes english_html, '<html lang="en">'
    assert_includes english_html, %(rel="canonical" href="#{english_url}")
    assert_includes english_html, %(hreflang="zh-CN" href="#{chinese_url}")
    assert_includes english_html, %(hreflang="en" href="#{english_url}")
    assert_includes english_html, %(hreflang="x-default" href="#{chinese_url}")
    assert_includes english_html, 'href="/posts/agent-skills-after-model-upgrade/" lang="zh-CN">阅读中文版</a>'
    assert_includes english_html, "Article status"
    assert_includes english_html, ">Current</span>"
    assert_includes english_html, ">Verified</dt>"
    assert_includes english_html, "Related articles"
    assert_includes english_html, "Contents"
    assert_includes english_html, "Back to English articles"
    assert_includes english_html, 'data-lang="en"'
    refute_includes english_html, ">文章状态<"
    refute_includes english_html, "返回文章列表"
  end

  def test_english_articles_are_in_sitemap_but_not_chinese_content_indexes
    sitemap = read_site("sitemap.xml")
    english_articles = [
      ["Skillshare Guide: Manage AI Agent Skills Across Claude, Codex, and Other Tools", "/en/posts/skillshare-guide/"],
      ["AGENTS.md Guide: A Practical Global Configuration for Codex and Other Coding Agents", "/en/posts/global-agents-context/"],
      ["Synchronize Codex AGENTS.md and Agent Skills Across Machines with GitHub and Skillshare", "/en/posts/github-skillshare-cross-machine-sync/"],
      ["How to Use Agent Skills After a Model Upgrade: Replace Generic Process with Specialized Constraints", "/en/posts/agent-skills-after-model-upgrade/"],
      ["From Score Guessing to a Calibrated Workflow: One Month Building a World Cup Prediction Skill", "/en/posts/worldcup-predictor-skill-development-retrospective/"],
      ["Microsoft Edge Goes Blank After Edge Updates: Recurrent Renderer-State Failures and a Data-Preserving Repair", "/en/posts/microsoft-edge-blank-pages-renderer-state-repair/"],
      ["DeepSeek Harness vs. Claude Code for DeepSeek V4: Which Is Better for Everyday Developers?", "/en/posts/deepseek-harness-vs-claude-code-v4/"],
      ["Why DeepSeek Harness Code Reviews Get Slower: Session-Log Diagnosis and a Low vs. High A/B Test", "/en/posts/deepseek-harness-low-high-session-log-analysis/"],
      ["Windows 11 USB Startup Chime and Code 43: Diagnosing an Unknown USB Device (Port Reset Failed)", "/en/posts/windows-usb-port-reset-failed-startup-chime/"]
    ]
    chinese_surfaces = {
      "homepage" => read_site("index.html"),
      "categories" => read_site("categories/index.html"),
      "tags" => read_site("tags/index.html"),
      "series" => read_site("series/index.html"),
      "status" => read_site("status/index.html"),
      "archive" => read_site("archive/index.html"),
      "search index" => read_site("search.json"),
      "RSS feed" => read_site("feed.xml")
    }

    english_articles.each do |title, path|
      assert_includes sitemap, "https://www.dayjia.com#{path}"

      chinese_surfaces.each do |surface_name, content|
        refute_includes content, title, "#{title.inspect} leaked into the Chinese #{surface_name}"
        refute_includes content, path, "#{path.inspect} leaked into the Chinese #{surface_name}"
      end
    end
  end

  def test_homepage_explains_the_blog_focus_and_starting_points
    html = read_site("index.html")
    intro = html[/<p class="home-intro".*?<\/p>/m]

    refute_nil intro
    assert_includes intro, "AI Agent 工具链、开发环境与网络排障"
    assert_includes intro, 'href="/status/"'
  end

  def test_about_page_explains_editorial_principles_and_site_identity
    html = read_site("about/index.html")

    %w[关注方向 写作原则 当前可用 待复核 已失效 Onlydreams dayjia.com].each do |text|
      assert_includes html, text
    end
    assert_includes html, 'href="/status/"'
  end

  def test_site_navigation_links_to_archive_page
    html = read_site("index.html")

    assert_includes html, 'href="/archive/"'
    assert_includes html, ">索引</a>"
  end

  def test_site_navigation_uses_explicit_page_allowlist
    config = YAML.load_file(File.join(ROOT, "_config.yml"))

    assert_equal(
      ["about.md", "search.md", "series.md", "archive.md", "en/index.md"],
      config["header_pages"]
    )
  end

  def test_mobile_navigation_keeps_its_control_keyboard_reachable
    header = File.read(File.join(ROOT, "_includes", "header.html"))
    styles = read_scss_sources

    assert_includes header, 'class="nav-trigger"'
    assert_includes header, 'for="nav-trigger"'
    assert_includes header, 'class="screen-reader-text"'
    assert_includes styles, ".screen-reader-text"
    assert_includes styles, ".nav-trigger:focus-visible + label"
  end

  def test_archive_page_groups_secondary_browsing_entries
    html = read_site("archive/index.html")
    styles = read_scss_sources

    assert_includes html, "从不同维度定位需要的技术笔记"
    assert_includes html, 'href="/categories/"'
    assert_includes html, 'href="/tags/"'
    assert_includes html, 'href="/status/"'
    assert_includes html, 'class="archive-grid"'
    assert_includes styles, ".archive-grid"
    assert_includes styles, ".archive-card"
  end

  def test_not_found_page_offers_static_recovery_paths
    html = read_site("404.html")
    styles = read_scss_sources

    assert_includes html, "页面未找到"
    assert_includes html, "404"
    assert_includes html, 'name="robots" content="noindex, follow"'
    assert_includes html, 'href="/"'
    assert_includes html, 'href="/search/"'
    assert_includes html, 'href="/series/"'
    assert_includes html, 'href="/archive/"'
    assert_includes styles, ".not-found-page"
    assert_includes html, 'class="not-found-primary-action"'
    assert_includes html, 'class="not-found-links"'
    assert_includes html, 'class="not-found-link"'
    assert_includes styles, ".not-found-primary-action"
    assert_includes styles, ".not-found-links"
    assert_includes styles, ".not-found-link"
  end

  def test_internal_docs_are_not_published_or_listed_in_navigation
    html = read_site("index.html")

    refute_includes html, "文章状态信息块实现计划"
    refute_includes html, "文章状态信息块设计"
    refute_includes html, "专题页实现计划"
    refute_includes html, "专题页设计"
    refute_includes html, 'href="/docs/'
    refute_path_exists File.join(SITE, "docs")
  end

  def test_internal_maintenance_scripts_are_not_published
    refute_path_exists File.join(SITE, "bin")
    refute_path_exists File.join(SITE, "bin", "test")
    refute_path_exists File.join(SITE, "bin", "test.ps1")
  end

  def test_post_pages_render_status_block_when_status_front_matter_exists
    html = read_site("posts/global-agents-context/index.html")
    status_block = html[/<section class="post-status".*?<\/section>/m]
    styles = read_scss_sources

    refute_nil status_block
    assert_includes status_block, 'class="post-status"'
    assert_includes status_block, 'class="post-status-heading"'
    assert_includes status_block, 'class="post-status-badge post-status-badge--current"'
    assert_includes status_block, 'class="post-status-title"'
    assert_includes status_block, "文章状态"
    assert_includes status_block, "状态"
    assert_includes status_block, "当前可用"
    assert_includes status_block, "最后验证"
    assert_includes status_block, "2026-09-05"
    assert_includes status_block, "适用环境"
    assert_includes status_block, "Windows / Codex / GLOBAL_AGENTS.md v2.5"
    assert_includes status_block, "风险提示"
    assert_includes status_block, "未逐条进行规则效果的行为回归"
    assert_includes styles, ".post-status"
    assert_includes styles, ".post-status-title"
    assert_includes styles, ".post-status-list"
  end

  def test_status_block_does_not_render_on_regular_pages
    html = read_site("about/index.html")

    refute_includes html, 'class="post-status"'
  end

  def test_status_verified_does_not_create_date_modified
    post_path = Dir[File.join(ROOT, "_posts/*.md")].find do |path|
      front_matter = post_front_matter(path)

      front_matter["status"] && !front_matter.key?("updated")
    end

    refute_nil post_path, "expected at least one post with status metadata and no updated field"

    slug = File.basename(post_path, ".md").sub(/\A\d{4}-\d{2}-\d{2}-/, "")
    html = read_site("posts/#{slug}/index.html")

    refute_includes html, 'itemprop="dateModified"'
  end

  def post_front_matter(path)
    match = File.read(path).match(/\A---\s*\n(.*?)\n---\s*\n/m)

    refute_nil match, "#{path} must start with YAML front matter"

    YAML.safe_load(match[1], permitted_classes: [Date, Time], aliases: true)
  end

  def test_post_status_include_skips_blank_fields_and_escapes_values
    html = render_post_status(
      "label" => " <strong>当前可用</strong> ",
      "verified" => "",
      "environment" => "   ",
      "risk" => "Risk <script>alert(1)</script>"
    )

    assert_includes html, 'class="post-status-badge post-status-badge--default"'
    assert_includes html, "&lt;strong&gt;当前可用&lt;/strong&gt;"
    assert_includes html, "<dt>风险提示</dt>"
    assert_includes html, "Risk &lt;script&gt;alert(1)&lt;/script&gt;"
    refute_includes html, "<dt>最后验证</dt>"
    refute_includes html, "<dt>适用环境</dt>"
    refute_includes html, "<strong>当前可用</strong>"
    refute_includes html, "<script>"
  end

  def test_post_pages_render_toc
    html = read_site("posts/auto-proxy-setup/index.html")

    assert_includes html, 'class="post-toc"'
    assert_includes html, 'class="post-toc-mobile"'
    assert_includes html, 'data-toc-source=".post-content"'
    assert_includes html, 'id="markdown-toc-mobile"'
    assert_includes html, "目录需要启用 JavaScript 后显示。"
    refute_includes html, "toc_from_html"
    assert_operator html.index('class="post-toc-mobile"'), :<, html.index('itemprop="articleBody"')
    assert_operator html.index('itemprop="articleBody"'), :<, html.index('class="post-toc"')
  end

  def test_toc_is_generated_without_custom_jekyll_plugins
    script = File.read(File.join(ROOT, "assets/js/page-enhancements.js"))

    assert_includes script, "initPostToc"
    assert_includes script, "querySelectorAll(\"h2[id], h3[id]\")"
    assert_includes script, "data-toc-source"
    assert_includes script, "post-toc-mobile"
    assert_includes script, "window.SiteEnhancements.initPostToc"
    refute_path_exists File.join(ROOT, "_plugins", "toc_filter.rb")
    refute_path_exists File.join(ROOT, "_plugins", "source_file_tag.rb")
    refute_path_exists File.join(ROOT, ".github", "workflows", "pages.yml")
  end

  def test_client_toc_builds_nested_links_from_article_headings
    result = run_page_enhancements_dom_test(<<~JS)
      const toc = buildToc([
        new Element("h2", { id: "intro", textContent: "Intro <safe>" }),
        new Element("h3", { id: "details", textContent: "Details" }),
        new Element("h2", { id: "next", textContent: "Next" })
      ]);

      assert(toc.hidden === false, "toc should be visible");
      assert(toc.list.children.length === 2, "toc should contain two top-level items");
      assert(toc.list.children[0].children[0].href === "#intro", "first link should target first h2");
      assert(toc.list.children[0].children[0].textContent === "Intro <safe>", "link text should use textContent");
      assert(toc.list.children[0].children[1].children[0].children[0].href === "#details", "h3 should nest below previous h2");
      assert(toc.list.children[1].children[0].href === "#next", "second h2 should be top-level");
      assert(toc.mobileToc.hidden === false, "mobile toc should be visible");
      assert(toc.mobileToc.list.children.length === 2, "mobile toc should contain two top-level items");
      assert(toc.mobileToc.list.children[0].children[0].href === "#intro", "mobile toc should target first h2");
      assert(toc.mobileToc.list.children[0].children[1].children[0].children[0].href === "#details", "mobile h3 should nest below previous h2");
    JS

    assert_equal "", result
  end

  def test_client_toc_hides_empty_heading_lists
    result = run_page_enhancements_dom_test(<<~JS)
      const toc = buildToc([]);
      assert(toc.hidden === true, "toc should stay hidden without headings");
      assert(toc.list.children.length === 0, "empty toc should not create items");
      assert(toc.mobileToc.hidden === true, "mobile toc should stay hidden without headings");
      assert(toc.mobileToc.list.children.length === 0, "empty mobile toc should not create items");
    JS

    assert_equal "", result
  end

  def test_code_copy_button_behavior_is_available
    script = File.read(File.join(ROOT, "assets/js/code-copy.js"))
    zh_article = read_site("posts/microsoft-edge-blank-pages-renderer-state-repair/index.html")
    en_article = read_site("en/posts/microsoft-edge-blank-pages-renderer-state-repair/index.html")

    assert_includes script, "initCodeCopyButtons"
    assert_includes script, "navigator.clipboard.writeText"
    assert_includes script, "copyTextFallback"
    assert_includes script, "return copyTextFallback(text)"
    assert_includes script, "getPromptCommand"
    assert_includes script, "isCommandBlock"
    assert_includes script, "copyText(getCopyText(wrapper, code))"
    assert_includes script, "code-copy-button"
    assert_includes script, "existingButtons"
    assert_includes script, "button.remove()"
    assert_includes script, "button.disabled = true"
    assert_includes script, "button.dataset.defaultLabel"
    assert_includes script, 'button.setAttribute("aria-live", "polite")'
    assert_includes script, 'copyBlock.dataset.copyMode === "raw"'
    assert_includes script, '.highlighter-rouge, .source-code-block'
    assert_includes script, "button.dataset.copyingLabel"
    assert_includes script, "button.dataset.copiedLabel"
    assert_includes script, "button.dataset.copyErrorLabel"

    styles = read_scss_sources
    assert_includes styles, "min-width: 4.75rem"
    assert_includes styles, '.code-copy-button[data-state="success"]'
    assert_includes styles, '.code-copy-button[data-state="error"]'
    assert_includes styles, ".code-copy-button:focus-visible"
    assert_includes styles, ".source-disclosure__summary:focus-visible"
    assert_includes styles, ".source-code-block.code-block-with-copy pre"
    assert_includes styles, 'max-height: unquote("min(68vh, 44rem)")'

    [zh_article, en_article].each do |article|
      assert_includes article, '<details class="source-disclosure">'
      assert_includes article, 'class="source-disclosure__summary"'
      assert_includes article, 'class="source-disclosure__meta"'
      assert_includes article, 'class="source-code-block" data-copy-mode="raw"'
    end
    assert_includes zh_article, 'data-copying-label="复制中" data-copied-label="已复制" data-copy-error-label="复制失败"'
    assert_includes en_article, 'data-copying-label="Copying" data-copied-label="Copied" data-copy-error-label="Copy failed"'
  end

  def test_code_copy_button_strips_prompts_but_preserves_full_source
    result = run_code_copy_dom_test

    assert_equal(
      {
        "button_labels" => ["复制命令", "复制", "复制命令", "复制命令", "Copy full source"],
        "success_labels" => ["已复制", "已复制", "已复制", "已复制", "Copied"],
        "copied_texts" => [
          "brew install ruby\nbundle install",
          "> keep this quoted text",
          "# script comment\nbrew update\nbrew install ruby",
          "cat <<'EOF'\nhello\nEOF\nprintf done \\\n  now",
          "$ErrorActionPreference = \"Stop\"\nPS C:\\> keep this source line\n"
        ]
      },
      result
    )
  end

  def test_search_page_and_index_are_available
    html = read_site("search/index.html")
    index = JSON.parse(read_site("search.json"))
    script = File.read(File.join(ROOT, "assets/js/search.js"))
    styles = read_scss_sources

    assert_includes html, 'id="search-input"'
    assert_includes html, 'id="search-category"'
    assert_includes html, 'id="search-tag"'
    assert_includes html, 'id="search-status-filter"'
    assert_includes html, 'id="search-results"'
    assert_includes html, "/search.json"
    assert index.any? { |item| item["title"].include?("Claude") && item["url"] == "/posts/macos-claude-deepseek/" }
    assert index.all? { |item| item["content"].length <= 800 }
    assert index.all? { |item| item["status"].is_a?(String) }
    assert_includes script, "initSiteSearch"
    assert_includes script, "renderSearchResults"
    assert_includes script, "加载搜索索引"
    assert_includes script, "URLSearchParams"
    assert_includes script, "history.replaceState"
    assert_includes script, "createHighlightedText"
    assert_includes script, "compositionstart"
    assert_includes script, "compositionend"
    assert_includes script, "if (composing) return"
    assert_includes styles, ".search-filters"
    assert_includes styles, ".search-highlight"
  end

  def test_search_supports_deep_links_filters_and_safe_highlighting
    result = run_search_dom_test

    assert_equal "codex", result.fetch("initial_query")
    assert_equal "AI", result.fetch("initial_category")
    assert_equal "当前可用", result.fetch("initial_status")
    assert_equal 1, result.fetch("initial_result_count")
    assert_equal 1, result.fetch("initial_highlight_count")
    assert_equal 0, result.fetch("initial_image_element_count")
    assert_equal 0, result.fetch("filtered_result_count")
    assert_includes result.fetch("synced_url"), "q=codex"
    assert_includes result.fetch("synced_url"), "category=AI"
    assert_includes result.fetch("synced_url"), "tag=proxy"
    assert_includes result.fetch("synced_url"), "status=%E5%BD%93%E5%89%8D%E5%8F%AF%E7%94%A8"
  end

  def test_posts_use_default_open_graph_share_card
    html = read_site("posts/global-agents-context/index.html")
    config = YAML.load_file(File.join(ROOT, "_config.yml"))
    share_card = File.join(ROOT, "assets", "images", "onlydreams-og-card.png")

    post_defaults = config.fetch("defaults").find do |entry|
      entry.dig("scope", "type") == "posts"
    end

    refute_nil post_defaults
    assert_equal "/assets/images/onlydreams-og-card.png", post_defaults.dig("values", "image", "path")
    assert_equal 1200, post_defaults.dig("values", "image", "width")
    assert_equal 630, post_defaults.dig("values", "image", "height")
    assert_equal "Onlydreams 技术笔记", post_defaults.dig("values", "image", "alt")
    assert_path_exists share_card
    assert_equal [1200, 630], File.binread(share_card, 24).byteslice(16, 8).unpack("N2")
    assert_includes html, 'property="og:image" content="https://www.dayjia.com/assets/images/onlydreams-og-card.png"'
    assert_includes html, 'property="twitter:image" content="https://www.dayjia.com/assets/images/onlydreams-og-card.png"'
    assert_includes html, 'property="og:image:width" content="1200"'
    assert_includes html, 'property="og:image:height" content="630"'
    assert_includes html, 'property="og:image:alt" content="Onlydreams 技术笔记"'
  end

  def test_posts_render_updated_time_when_present
    html = read_site("posts/macos-claude-deepseek/index.html")

    assert_includes html, "更新于"
    assert_includes html, "2026-07-13"
    assert_includes html, 'itemprop="dateModified"'
    assert_includes html, '"dateModified":"2026-07-13'
  end

  def test_markdown_images_render_with_lazy_loading_hints
    html = read_site("posts/macos-claude-deepseek/index.html")

    assert_includes html, 'src="/assets/images/2026-04-30-macos-claude-deepseek/config.jpg"'
    assert_includes html, 'alt="Claude 旧版第三方推理配置界面"'
    assert_includes html, 'loading="lazy"'
    assert_includes html, 'decoding="async"'
  end

  def test_paginated_post_lists_show_excerpts_tags_and_updated_time
    html = read_site("index.html")
    paginated_html = ([File.join(SITE, "index.html")] + Dir[File.join(SITE, "page*/index.html")].sort)
      .map { |path| File.read(path) }
      .join("\n")
    tags_html = read_site("tags/index.html")

    assert_includes html, 'class="post-card-excerpt"'
    assert_includes html, 'class="post-card-tags"'
    assert_includes paginated_html, "/tags/#tag-codex"
    assert_includes tags_html, 'id="tag-codex"'
    assert_includes paginated_html, 'class="post-updated"'
    assert_includes paginated_html, "<time datetime="
  end

  def test_home_page_exposes_each_topic_once_before_the_article_list
    html = read_site("index.html")
    topics = html[/<section class="home-topics".*?<\/section>/m]

    refute_nil topics
    assert_includes topics, "按主题探索"
    %w[ai-agent network-proxy].each do |key|
      link = %(href="/series/#series-#{key}")
      assert_includes topics, link
      assert_equal 1, html.scan(link).size
    end
    assert_operator html.index(topics), :<, html.index('class="post-list-heading"')
  end

  def test_public_contact_uses_github_without_noreply_email
    home_html = read_site("index.html")
    about_html = read_site("about/index.html")

    refute_includes home_html, "mailto:"
    refute_includes home_html, "users.noreply.github.com"
    assert_includes home_html, "https://github.com/Onlydreams"
    assert_includes about_html, "技术交流可以通过文章评论或 GitHub 联系我。"
  end

  def test_site_declares_a_theme_matched_favicon_and_manifest
    html = read_site("index.html")
    favicon = File.read(File.join(ROOT, "assets", "favicon.svg"))
    manifest = JSON.parse(File.read(File.join(ROOT, "site.webmanifest")))
    legacy_favicon = File.join(ROOT, "favicon.ico")

    assert_includes html, 'rel="icon" href="/assets/favicon.svg" type="image/svg+xml"'
    assert_includes html, 'rel="alternate icon" href="/favicon.ico" type="image/x-icon"'
    assert_includes html, 'rel="manifest" href="/site.webmanifest"'
    assert_includes favicon, 'fill="#1e1d1a"'
    assert_includes favicon, 'stroke="#e88c6a"'
    assert_equal "/assets/favicon.svg", manifest.fetch("icons").first.fetch("src")
    legacy_icon = manifest.fetch("icons").find { |icon| icon.fetch("src") == "/favicon.ico" }
    refute_nil legacy_icon
    assert_equal "image/x-icon", legacy_icon.fetch("type")
    assert_equal "16x16 32x32 48x48 64x64", legacy_icon.fetch("sizes")
    assert File.file?(legacy_favicon), "expected a root favicon.ico fallback"

    favicon_data = File.binread(legacy_favicon)
    assert_operator favicon_data.bytesize, :>=, 6
    reserved, image_type, image_count = favicon_data.unpack("v3")
    assert_equal [0, 1, 4], [reserved, image_type, image_count]

    directory_size = 6 + (image_count * 16)
    assert_operator favicon_data.bytesize, :>=, directory_size
    image_entries = image_count.times.map do |index|
      entry = favicon_data.byteslice(6 + (index * 16), 16)
      width, height, _color_count, _entry_reserved, _planes, _bit_count, byte_length, byte_offset =
        entry.unpack("C4v2V2")

      {
        width: width.zero? ? 256 : width,
        height: height.zero? ? 256 : height,
        byte_length: byte_length,
        byte_offset: byte_offset
      }
    end

    assert_equal [[16, 16], [32, 32], [48, 48], [64, 64]],
                 image_entries.map { |entry| [entry.fetch(:width), entry.fetch(:height)] }
    image_entries.each do |entry|
      assert_operator entry.fetch(:byte_length), :>, 0
      assert_operator entry.fetch(:byte_offset), :>=, directory_size
      assert_operator entry.fetch(:byte_offset) + entry.fetch(:byte_length), :<=, favicon_data.bytesize
    end
    assert_equal "#1e1d1a", manifest.fetch("theme_color")
  end

  def test_post_pages_render_adjacent_post_navigation
    html = read_site("posts/global-agents-context/index.html")

    assert_includes html, 'class="post-adjacent-nav"'
    assert_includes html, "上一篇"
    assert_includes html, "/posts/skillshare-guide/"
    assert_includes html, "下一篇"
    assert_includes html, "/posts/codex-desktop-gpu-rendering-bug/"
  end

  def test_post_adjacent_navigation_renders_before_comments
    html = read_site("posts/codex-desktop-gpu-rendering-bug/index.html")

    adjacent_index = html.index('class="post-adjacent-nav"')
    comments_index = html.index('class="giscus-comments"')

    refute_nil adjacent_index
    refute_nil comments_index
    assert_operator adjacent_index, :<, comments_index
  end

  def test_gpu_workaround_article_keeps_root_cause_unconfirmed
    html = read_site("posts/codex-desktop-gpu-rendering-bug/index.html")

    assert_includes html, "实际根因仍未确认"
    refute_includes html, "而是 Codex Desktop 在特定 macOS Intel / GPU 路径上的前端渲染 bug"
  end

  def test_single_adjacent_post_navigation_uses_directional_half_width_on_desktop
    styles = read_scss_sources

    assert_includes styles, "grid-template-columns: repeat(2, minmax(0, 1fr))"
    assert_includes styles, ".post-adjacent-link.next"
    assert_includes styles, "grid-column: 2"
    refute_includes styles, ".post-adjacent-link:only-child"
  end

  def test_post_pages_render_related_posts
    html = read_site("posts/codex-desktop-gpu-rendering-bug/index.html")
    related_posts = html[/<section class="related-posts".*?<\/section>/m]

    assert_includes html, 'class="related-posts"'
    assert_includes html, "相关文章"
    refute_nil related_posts
    assert_match(%r{href="/posts/[^"]+/"}, related_posts)
    assert_includes related_posts, '<span class="related-post-tags">'
    assert_match(%r{<span class="related-post-tags">\s*[^<]+ / [^<]+ / [^<]+\s*</span>}m, related_posts)
  end

  def test_posts_render_giscus_comments
    html = read_site("posts/macos-claude-deepseek/index.html")

    assert_includes html, "https://giscus.app/client.js"
    assert_includes html, 'data-repo="Onlydreams/Onlydreams.github.io"'
    assert_includes html, 'data-category="Announcements"'
    assert_includes html, 'data-theme-light="https://www.dayjia.com/assets/giscus-theme.css"'
    assert_includes html, 'data-theme-dark="https://www.dayjia.com/assets/giscus-theme-dark.css"'
    assert_includes html, 'data-lang="zh-CN"'
    refute_includes html, "https://onlydreams.github.io"

    script = File.read(File.join(ROOT, "assets/js/theme-toggle.js"))
    refute_includes script, "const GISCUS_LIGHT ="
    refute_includes script, "const GISCUS_DARK ="
    assert_includes script, "getGiscusThemeUrl"
  end

  def test_cloudflare_web_analytics_is_managed_at_the_edge_only
    html = read_site("index.html")
    config = File.read(File.join(ROOT, "_config.yml"))
    custom_head = File.read(File.join(ROOT, "_includes/custom-head.html"))

    refute_includes config, "cloudflare_web_analytics:"
    refute_includes custom_head, "static.cloudflareinsights.com/beacon.min.js"
    refute_includes custom_head, "data-cf-beacon"
    refute_includes html, "static.cloudflareinsights.com/beacon.min.js"
  end

  def test_google_fonts_are_loaded_from_head_without_css_import
    head = File.read(File.join(ROOT, "_includes/head.html"))
    main_scss = File.read(File.join(ROOT, "assets/main.scss"))

    assert_includes head, 'rel="preconnect" href="https://fonts.googleapis.com"'
    assert_includes head, 'rel="preconnect" href="https://fonts.gstatic.com" crossorigin'
    assert_includes head, "fonts.googleapis.com/css2?family=Poppins"
    assert_includes head, "&amp;family=Lora"
    assert_includes head, "&amp;display=swap"
    refute_includes main_scss, "@import url(\"https://fonts.googleapis.com"
  end

  def test_dynamic_taxonomy_labels_are_escaped_in_templates
    categories_page = File.read(File.join(ROOT, "categories.md"))
    tags_page = File.read(File.join(ROOT, "tags.md"))
    index_page = File.read(File.join(ROOT, "index.html"))
    related_posts = File.read(File.join(ROOT, "_includes", "related-posts.html"))
    series_post_item = File.read(File.join(ROOT, "_includes", "series-post-item.html"))

    assert_includes categories_page, "{{ category_name | escape }}"
    assert_includes tags_page, "{{ tag_name | escape }}"
    assert_includes index_page, "{{ tag | escape }}"
    assert_includes related_posts, '{{ post.tags | slice: 0, 3 | join: " / " | escape }}'
    assert_includes series_post_item, "{{ tag | escape }}"

    categories_html = read_site("categories/index.html")
    tags_html = read_site("tags/index.html")
    assert_includes categories_html, "<h2>AI</h2>"
    assert_includes tags_html, "<h2>codex</h2>"
  end

  def test_default_layout_loads_javascript_by_page_capability
    post_html = read_site("posts/auto-proxy-setup/index.html")
    search_html = read_site("search/index.html")
    category_html = read_site("categories/index.html")

    [post_html, search_html, category_html].each do |html|
      assert_includes html, %("/assets/js/theme-toggle.js" defer)
      assert_includes html, %("/assets/js/page-enhancements.js" defer)
      refute_includes html, "/assets/js/theme.js"
    end

    assert_includes post_html, %("/assets/js/code-copy.js" defer)
    refute_includes post_html, "/assets/js/search.js"
    assert_includes search_html, %("/assets/js/search.js" defer)
    refute_includes search_html, "/assets/js/code-copy.js"
    refute_includes category_html, "/assets/js/code-copy.js"
    refute_includes category_html, "/assets/js/search.js"
  end

  def test_navigation_pages_have_specific_descriptions_and_search_is_not_indexed
    expected_descriptions = {
      "about/index.html" => "关于 Onlydreams，以及这个聚焦开发环境、工具链和技术排障的个人博客。",
      "categories/index.html" => "按主题浏览 Onlydreams 的 macOS、AI、网络和开发工具技术笔记。",
      "series/index.html" => "沿着专题阅读 Onlydreams 的配置、排障和 AI Agent 工作流技术笔记。",
      "status/index.html" => "查看 Onlydreams 技术文章的当前可用性、最后验证时间和适用环境。",
      "tags/index.html" => "按关键词浏览 Onlydreams 的开发工具、网络、AI Agent 和效率优化文章。"
    }

    expected_descriptions.each do |path, description|
      assert_includes read_site(path), %(name="description" content="#{description}")
    end

    search_html = read_site("search/index.html")
    sitemap = read_site("sitemap.xml")
    assert_includes search_html, 'name="description" content="在 Onlydreams 技术博客中按工具、命令和主题查找文章。"'
    assert_includes search_html, 'name="robots" content="noindex, follow"'
    refute_includes sitemap, "https://www.dayjia.com/search/"
  end

  def test_cross_platform_test_entrypoints_are_available
    bash_script = File.read(File.join(ROOT, "bin/test"))
    powershell_script = File.read(File.join(ROOT, "bin/test.ps1"))
    bash_preflight = File.read(File.join(ROOT, "bin/preflight"))
    powershell_preflight = File.read(File.join(ROOT, "bin/preflight.ps1"))

    assert_includes bash_script, 'source "$ROOT_DIR/bin/preflight"'
    assert_includes bash_script, "run_project_bundle exec ruby test/site_features_test.rb"
    assert_includes powershell_script, 'preflight.ps1")'
    assert_includes powershell_script, "Gem.bin_path('jekyll', 'jekyll')"
    assert_includes powershell_script, '"-rbundler/setup" "test/site_features_test.rb"'
    assert_includes powershell_script, 'test\edge_repair_script_test.ps1'
    assert_includes bash_preflight, "unset BUNDLE_PATH BUNDLE_GEMFILE BUNDLE_BIN_PATH GEM_HOME GEM_PATH RUBYOPT"
    assert_includes bash_preflight, "REQUIRED_RUBY"
    assert_includes bash_preflight, "ruby_version_compatible.rb"
    assert_includes powershell_preflight, "Remove-Item Env:BUNDLE_PATH"
    assert_includes powershell_preflight, "Remove-Item Env:GEM_HOME"
    assert_includes powershell_preflight, "ruby_version_compatible.rb"
    assert_includes bash_preflight, '"_${ONLYDREAMS_BUNDLER_VERSION}_" --version'
    assert_includes powershell_preflight, '("_{0}_" -f $bundlerVersion) --version'
    assert_includes powershell_preflight, "ONLYDREAMS_RUBY"
    assert_includes powershell_preflight, '("_{0}_" -f $env:ONLYDREAMS_BUNDLER_VERSION)'
    assert_includes powershell_preflight, "$LASTEXITCODE"
  end

  def test_local_ruby_accepts_forward_patches_only_within_the_ci_minor_series
    baseline = "3.3.11"

    assert OnlydreamsRubyVersion.compatible?(required: baseline, actual: "3.3.11")
    assert OnlydreamsRubyVersion.compatible?(required: baseline, actual: "3.3.12")
    refute OnlydreamsRubyVersion.compatible?(required: baseline, actual: "3.3.10")
    refute OnlydreamsRubyVersion.compatible?(required: baseline, actual: "3.4.0")
    refute OnlydreamsRubyVersion.compatible?(required: baseline, actual: "3.2.99")
  end

  def test_indexnow_wait_checks_expected_site_urls
    script = File.read(File.join(ROOT, ".github/scripts/indexnow.rb"))

    assert_includes script, "expected_site_urls"
    assert_includes script, "missing_urls"
    assert_includes script, "Missing sitemap URLs"
    refute_includes script, "minimum_sitemap_url_count"
  end

  def test_indexnow_expected_urls_come_from_built_sitemap
    Dir.mktmpdir do |dir|
      sitemap_path = File.join(dir, "sitemap.xml")
      File.write(sitemap_path, <<~XML)
        <?xml version="1.0" encoding="UTF-8"?>
        <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
          <url><loc>https://www.dayjia.com/custom-post-path/</loc></url>
          <url><loc>https://other.example.com/ignored/</loc></url>
        </urlset>
      XML

      indexnow = IndexNow.new(
        "INDEXNOW_HOST" => "www.dayjia.com",
        "EXPECTED_SITEMAP_PATH" => sitemap_path
      )

      assert_equal ["https://www.dayjia.com/custom-post-path/"], indexnow.send(:expected_site_urls)
    end
  end

  def test_indexnow_wait_retries_ssl_certificate_errors
    indexnow = IndexNow.new("INDEXNOW_HOST" => "www.dayjia.com")

    def indexnow.fetch_body!(_uri)
      raise OpenSSL::SSL::SSLError, "certificate verify failed (hostname mismatch)"
    end

    _, warning = capture_io do
      assert_equal "", indexnow.send(:fetch_body, URI("https://www.dayjia.com/sitemap.xml"))
    end

    assert_includes warning, "OpenSSL::SSL::SSLError"
    assert_includes warning, "certificate verify failed"
  end

  def test_indexnow_workflow_builds_local_sitemap_before_waiting
    workflow = File.read(File.join(ROOT, ".github/workflows/indexnow.yml"))

    assert_includes workflow, "bundle exec jekyll build"
    assert_includes workflow, "EXPECTED_SITEMAP_PATH: _site/sitemap.xml"
    assert_includes workflow, "INDEXNOW_HOST: www.dayjia.com"
    assert_includes workflow, "KEY_URL: https://www.dayjia.com/34366ad016cd48238ee20158d2a43852.txt"
    assert_includes workflow, "SITEMAP_URL: https://www.dayjia.com/sitemap.xml"
    assert_includes workflow, "INDEXNOW_KEY_LOCATION: https://www.dayjia.com/34366ad016cd48238ee20158d2a43852.txt"
    assert_includes workflow, "continue-on-error: true"
    assert_includes workflow, "if: steps.wait_for_sitemap.outcome == 'success'"
    refute_includes workflow, "onlydreams.github.io"
  end

  def test_indexnow_workflow_triggers_for_public_surface_changes
    workflow = File.read(File.join(ROOT, ".github/workflows/indexnow.yml"))

    [
      "_data/**",
      "series.md",
      "status.md",
      "bin/**",
      "test/**"
    ].each do |path|
      assert_includes workflow, %("#{path}")
    end
  end

  def test_ci_workflow_runs_full_site_tests
    workflow_path = File.join(ROOT, ".github/workflows/ci.yml")

    assert_path_exists workflow_path
    workflow = File.read(workflow_path)
    assert_includes workflow, "macos-15-intel"
    assert_includes workflow, "windows-latest"
    assert_includes workflow, "ruby-version: .ruby-version"
    %w[bin/preflight bin/setup bin/test bin/serve].each do |script|
      assert_includes workflow, "bash -n #{script}"
    end
    assert_includes workflow, "run: bash bin/test"
    assert_includes workflow, "run: .\\bin\\test.ps1"
  end

  def run_page_enhancements_dom_test(scenario)
    page_script = File.read(File.join(ROOT, "assets/js/page-enhancements.js"))
    runner = <<~JS
      const vm = require("node:vm");

      class Element {
        constructor(tagName, options = {}) {
          this.tagName = tagName.toUpperCase();
          this.id = options.id || "";
          this.textContent = options.textContent || "";
          this.dataset = options.dataset || {};
          this.children = [];
          this.hidden = Boolean(options.hidden);
          this.href = "";
        }

        appendChild(child) {
          child.parentElement = this;
          child.parentNode = this;
          this.children.push(child);
          return child;
        }

        querySelector(selector) {
          return this.querySelectorAll(selector)[0] || null;
        }

        querySelectorAll(selector) {
          const matches = [];

          function visit(node) {
            if (selector === "#markdown-toc" && node.id === "markdown-toc") {
              matches.push(node);
            } else if (selector === "ul" && node.tagName === "UL") {
              matches.push(node);
            } else if (
              selector === "h2[id], h3[id]" &&
              (node.tagName === "H2" || node.tagName === "H3") &&
              node.id
            ) {
              matches.push(node);
            }

            node.children.forEach(visit);
          }

          this.children.forEach(visit);
          return matches;
        }
      }

      function assert(condition, message) {
        if (!condition) {
          throw new Error(message);
        }
      }

      const document = {
        readyState: "loading",
        nodes: {},
        addEventListener() {},
        createElement(tagName) {
          return new Element(tagName);
        },
        getElementById() {
          return null;
        },
        querySelector(selector) {
          if (selector === ".post-toc[data-toc-source]") return this.nodes.toc || null;
          if (selector === ".post-toc-mobile[data-toc-source]") return this.nodes.mobileToc || null;
          if (selector === ".post-content") return this.nodes.source || null;
          return null;
        },
        querySelectorAll() {
          return [];
        }
      };

      const window = {
        document,
        location: { pathname: "/" },
        addEventListener() {},
        requestAnimationFrame(callback) {
          callback();
        },
        matchMedia() {
          return { matches: false };
        }
      };

      function buildToc(headings) {
        const toc = new Element("aside", {
          dataset: { tocSource: ".post-content" },
          hidden: true
        });
        const list = new Element("ul", { id: "markdown-toc" });
        const mobileToc = new Element("details", {
          dataset: { tocSource: ".post-content" },
          hidden: true
        });
        const mobileList = new Element("ul", { id: "markdown-toc-mobile" });
        const source = new Element("div");

        headings.forEach((heading) => source.appendChild(heading));
        toc.appendChild(list);
        mobileToc.appendChild(mobileList);
        toc.list = list;
        toc.mobileToc = mobileToc;
        mobileToc.list = mobileList;
        document.nodes = { toc, mobileToc, source };

        window.SiteEnhancements.initPostToc();
        return toc;
      }

      const sandbox = {
        Element,
        URL,
        assert,
        buildToc,
        document,
        window
      };

      vm.runInNewContext(#{JSON.generate(page_script)}, sandbox);
      vm.runInNewContext(#{JSON.generate(scenario)}, sandbox);
    JS

    stdout, stderr, status = Open3.capture3("node", "-", stdin_data: runner)

    assert status.success?, stderr

    stdout.strip
  end

  def run_search_dom_test
    search_script = File.read(File.join(ROOT, "assets/js/search.js"))
    runner = <<~JS
      const vm = require("node:vm");

      class Element {
        constructor(tagName, options = {}) {
          this.tagName = tagName.toUpperCase();
          this.id = options.id || "";
          this.className = options.className || "";
          this.attributes = options.attributes || {};
          this.children = [];
          this.listeners = {};
          this.value = options.value || "";
          this._textContent = options.textContent || "";
        }

        get textContent() {
          if (this.children.length === 0) return this._textContent;
          return this.children.map((child) => child.textContent).join("");
        }

        set textContent(value) {
          this._textContent = String(value);
          this.children = [];
        }

        set innerHTML(value) {
          this._textContent = String(value);
          this.children = [];
        }

        appendChild(child) {
          child.parentElement = this;
          this.children.push(child);
          return child;
        }

        addEventListener(name, callback) {
          this.listeners[name] = callback;
        }

        trigger(name) {
          this.listeners[name]();
        }

        getAttribute(name) {
          return this.attributes[name] || null;
        }
      }

      function findByTag(node, tagName) {
        const matches = [];

        function visit(current) {
          if (current.tagName === tagName) matches.push(current);
          (current.children || []).forEach(visit);
        }

        visit(node);
        return matches;
      }

      function assert(condition, message) {
        if (!condition) throw new Error(message);
      }

      const input = new Element("input", {
        id: "search-input",
        attributes: { "data-search-index": "/search.json" }
      });
      const category = new Element("select", { id: "search-category" });
      const tag = new Element("select", { id: "search-tag" });
      const status = new Element("select", { id: "search-status-filter" });
      const results = new Element("ol", { id: "search-results" });
      const searchStatus = new Element("p", { id: "search-status" });
      const nodes = {
        "search-input": input,
        "search-category": category,
        "search-tag": tag,
        "search-status-filter": status,
        "search-results": results,
        "search-status": searchStatus
      };
      const index = [
        {
          title: "<img src=x> Codex guide",
          url: "/posts/codex-guide/",
          date: "2026-07-05",
          categories: ["AI"],
          tags: ["codex"],
          status: "当前可用",
          content: "Codex 的安全搜索与配置说明。"
        },
        {
          title: "网络代理笔记",
          url: "/posts/proxy/",
          date: "2026-07-04",
          categories: ["工具"],
          tags: ["proxy"],
          status: "待复核",
          content: "网络代理的排障路径。"
        }
      ];

      const document = {
        readyState: "complete",
        addEventListener() {},
        createElement(tagName) {
          return new Element(tagName);
        },
        createTextNode(text) {
          return { tagName: "#TEXT", textContent: String(text), children: [] };
        },
        getElementById(id) {
          return nodes[id] || null;
        }
      };
      const window = {
        document,
        location: {
          pathname: "/search/",
          search: "?q=codex&category=AI&status=%E5%BD%93%E5%89%8D%E5%8F%AF%E7%94%A8",
          hash: ""
        },
        history: {
          replaceState(_state, _title, url) {
            window.lastUrl = url;
          }
        }
      };
      const sandbox = {
        URLSearchParams,
        console,
        document,
        fetch() {
          return Promise.resolve({
            ok: true,
            json() {
              return Promise.resolve(index);
            }
          });
        },
        window
      };

      async function run() {
        vm.runInNewContext(#{JSON.generate(search_script)}, sandbox);
        for (let step = 0; step < 4; step += 1) await Promise.resolve();

        const initialResultCount = results.children.length;
        assert(initialResultCount === 1, "deep link should render one result");
        const firstLink = results.children[0].children[0];
        const initialHighlightCount = findByTag(firstLink, "MARK").length;
        const initialImageElementCount = findByTag(firstLink, "IMG").length;

        tag.value = "proxy";
        tag.trigger("change");

        console.log(JSON.stringify({
          initial_query: input.value,
          initial_category: category.value,
          initial_status: status.value,
          initial_result_count: initialResultCount,
          initial_highlight_count: initialHighlightCount,
          initial_image_element_count: initialImageElementCount,
          filtered_result_count: results.children.length,
          synced_url: window.lastUrl
        }));
      }

      run().catch((error) => {
        console.error(error.stack || error.message);
        process.exitCode = 1;
      });
    JS

    stdout, stderr, process_status = Open3.capture3("node", "-", stdin_data: runner)

    assert process_status.success?, stderr

    JSON.parse(stdout)
  end

  def render_post_status(status)
    template = Liquid::Template.parse(File.read(File.join(ROOT, "_includes", "post-status.html")))

    template.render!("page" => { "status" => status })
  end

  def run_code_copy_dom_test
    code_copy_script = File.read(File.join(ROOT, "assets/js/code-copy.js"))
    runner = <<~JS
      const vm = require("node:vm");

      class Element {
        constructor(tagName, options = {}) {
          this.tagName = tagName.toUpperCase();
          this.className = options.className || "";
          this.textContent = options.textContent || "";
          this.children = [];
          this.dataset = {};
          this.attributes = {};
          this.listeners = {};
          this.disabled = false;
          this.classList = {
            add: (className) => {
              if (!this.className.split(/\s+/).includes(className)) {
                this.className = [this.className, className].filter(Boolean).join(" ");
              }
            }
          };
        }

        appendChild(child) {
          this.children.push(child);
          return child;
        }

        remove() {
          this.removed = true;
        }

        setAttribute(name, value) {
          this.attributes[name] = value;
        }

        addEventListener(name, callback) {
          this.listeners[name] = callback;
        }

        closest(selector) {
          let node = this;

          while (node) {
            if (
              selector === ".highlighter-rouge" &&
              node.className.split(/\s+/).includes("highlighter-rouge")
            ) {
              return node;
            }

            node = node.parentElement;
          }

          return null;
        }

        querySelector(selector) {
          return this.querySelectorAll(selector)[0] || null;
        }

        querySelectorAll(selector) {
          const matches = [];

          function visit(node) {
            if (selector === "pre code" && node.tagName === "CODE") {
              matches.push(node);
            } else if (
              selector === ".highlight" &&
              node.className.split(/\s+/).includes("highlight")
            ) {
              matches.push(node);
            } else if (selector === ".code-copy-button" && node.className === "code-copy-button") {
              matches.push(node);
            }

            node.children.forEach(visit);
          }

          this.children.forEach(visit);
          return matches;
        }
      }

      function codeBlock(wrapperClass, text) {
        const wrapper = new Element("div", { className: wrapperClass + " highlighter-rouge" });
        const block = new Element("div", { className: "highlight" });
        const pre = new Element("pre");
        const code = new Element("code", { textContent: text });
        pre.appendChild(code);
        block.appendChild(pre);
        wrapper.appendChild(block);
        return wrapper;
      }

      function sourceBlock(text) {
        const wrapper = new Element("div", { className: "source-code-block" });
        wrapper.dataset.copyMode = "raw";
        wrapper.dataset.copyLabel = "Copy full source";
        wrapper.dataset.copyingLabel = "Copying";
        wrapper.dataset.copiedLabel = "Copied";
        wrapper.dataset.copyErrorLabel = "Copy failed";
        const pre = new Element("pre");
        const code = new Element("code", {
          className: "language-powershell",
          textContent: text
        });
        pre.appendChild(code);
        wrapper.appendChild(pre);
        return wrapper;
      }

      const commandBlock = codeBlock(
        "language-bash",
        "$ brew install ruby\\ninstalled output\\n$ bundle install\\n"
      );
      const textBlock = codeBlock("language-text", "> keep this quoted text\\n");
      const shellScriptBlock = codeBlock(
        "language-bash",
        "# script comment\\nbrew update\\nbrew install ruby\\n"
      );
      const heredocBlock = codeBlock(
        "language-bash",
        ["$ cat <<'EOF'", "hello", "EOF", "output", "$ printf done \\\\", "  now"].join("\\n") + "\\n"
      );
      const fullSourceBlock = sourceBlock(
        '$ErrorActionPreference = "Stop"\\nPS C:\\\\> keep this source line\\n'
      );
      const blocks = [commandBlock, textBlock, shellScriptBlock, heredocBlock, fullSourceBlock];
      const copiedTexts = [];

      const document = {
        readyState: "complete",
        body: new Element("body"),
        addEventListener() {},
        createElement(tagName) {
          return new Element(tagName);
        },
        querySelectorAll(selector) {
          if (selector === ".highlighter-rouge, .source-code-block") {
            return blocks;
          }
          return [];
        },
        execCommand() {
          return false;
        }
      };

      const window = {
        document,
        isSecureContext: true,
        setTimeout() {
          return 1;
        },
        clearTimeout() {}
      };

      const navigator = {
        clipboard: {
          writeText(text) {
            copiedTexts.push(text);
            return Promise.resolve();
          }
        }
      };

      const sandbox = {
        document,
        navigator,
        Promise,
        window
      };

      vm.runInNewContext(#{JSON.generate(code_copy_script)}, sandbox);

      const buttonLabels = blocks.map((block) => block.querySelector(".code-copy-button").textContent);
      blocks.forEach((block) => block.querySelector(".code-copy-button").listeners.click());

      setImmediate(() => {
        process.stdout.write(JSON.stringify({
          button_labels: buttonLabels,
          success_labels: blocks.map((block) => block.querySelector(".code-copy-button").textContent),
          copied_texts: copiedTexts
        }));
      });
    JS

    stdout, stderr, status = Open3.capture3("node", "-", stdin_data: runner)

    assert status.success?, stderr

    JSON.parse(stdout)
  end
end
