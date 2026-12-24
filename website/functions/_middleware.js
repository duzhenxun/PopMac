import {
  COMPARISON_MATRIX,
  FAQ_ITEMS,
  GATEKEEPER_UI,
  HOME_SEO,
  LANG_BY_CODE,
  LANG_BY_SLUG,
  SEO_LANGS,
  SITE_ORIGIN,
  TOPIC_PAGES,
  TOPIC_SLUGS,
  UI_CHROME,
  buildBreadcrumbJsonLd,
  buildCanonicalUrl,
  buildFaqJsonLd,
  buildHowToJsonLd,
  buildHreflangLinksHtml,
  buildPagePath,
  buildSoftwareJsonLd,
  escapeHtml,
} from "../lib/seo.js";

const TOPIC_SET = new Set(TOPIC_SLUGS);

function parseLocalizedRoute(pathname) {
  if (pathname === "/" || pathname === "") {
    return { kind: "home", langCode: "en", topicSlug: "", redirect: null };
  }

  // Normalize segments without empty strings
  const rawSegments = pathname.split("/").filter(Boolean);
  if (rawSegments.length === 0 || rawSegments.length > 2) return null;

  const first = rawSegments[0].toLowerCase();

  // Canonicalize /en/... -> /...
  if (first === "en") {
    if (rawSegments.length === 1) {
      return { kind: "redirect", redirect: "/" };
    }
    const maybeTopic = rawSegments[1].toLowerCase();
    if (TOPIC_SET.has(maybeTopic)) {
      return { kind: "redirect", redirect: `/${maybeTopic}/` };
    }
    return null;
  }

  // Case 1: /<lang>/ or /<lang>/<topic>/
  const langMeta = LANG_BY_SLUG[first];
  if (langMeta) {
    if (rawSegments.length === 1) {
      if (!pathname.endsWith("/")) {
        return { kind: "redirect", redirect: `/${langMeta.slug}/` };
      }
      return { kind: "home", langCode: langMeta.code, topicSlug: "", redirect: null };
    }
    const second = rawSegments[1].toLowerCase();
    if (!TOPIC_SET.has(second)) return null;
    if (!pathname.endsWith("/")) {
      return { kind: "redirect", redirect: `/${langMeta.slug}/${second}/` };
    }
    return { kind: "topic", langCode: langMeta.code, topicSlug: second, redirect: null };
  }

  // Case 2: /<topic>/ (default English)
  if (rawSegments.length === 1 && TOPIC_SET.has(first)) {
    if (!pathname.endsWith("/")) {
      return { kind: "redirect", redirect: `/${first}/` };
    }
    return { kind: "topic", langCode: "en", topicSlug: first, redirect: null };
  }

  return null;
}

function buildHeadSeoBlock({ langCode, topicSlug, title, description, keywords, ogImage, jsonLdBlocks }) {
  const lang = LANG_BY_CODE[langCode] || LANG_BY_CODE.en;
  const canonical = buildCanonicalUrl(langCode, topicSlug);
  const ogAlternates = SEO_LANGS.filter((l) => l.code !== lang.code)
    .map((l) => `  <meta property="og:locale:alternate" content="${l.ogLocale}" />`)
    .join("\n");
  const jsonLdHtml = jsonLdBlocks
    .map((json) => `  <script type="application/ld+json">${json}</script>`)
    .join("\n");

  return [
    `  <meta name="keywords" content="${escapeHtml(keywords)}" />`,
    `  <meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1" />`,
    `  <link rel="canonical" href="${canonical}" />`,
    buildHreflangLinksHtml(topicSlug),
    `  <meta property="og:type" content="website" />`,
    `  <meta property="og:site_name" content="PopMac" />`,
    `  <meta property="og:title" content="${escapeHtml(title)}" />`,
    `  <meta property="og:description" content="${escapeHtml(description)}" />`,
    `  <meta property="og:url" content="${canonical}" />`,
    `  <meta property="og:locale" content="${lang.ogLocale}" />`,
    ogAlternates,
    `  <meta property="og:image" content="${SITE_ORIGIN}${ogImage}" />`,
    `  <meta property="og:image:width" content="1920" />`,
    `  <meta property="og:image:height" content="1152" />`,
    `  <meta name="twitter:card" content="summary_large_image" />`,
    `  <meta name="twitter:title" content="${escapeHtml(title)}" />`,
    `  <meta name="twitter:description" content="${escapeHtml(description)}" />`,
    `  <meta name="twitter:image" content="${SITE_ORIGIN}${ogImage}" />`,
    jsonLdHtml,
    `  <script>window.__POPMAC_SSR_LANG__=${JSON.stringify(lang.code)};</script>`,
  ].join("\n");
}

function renderTopicPageHtml(langCode, topicSlug) {
  const lang = LANG_BY_CODE[langCode] || LANG_BY_CODE.en;
  const pageConfig = TOPIC_PAGES[topicSlug];
  const content = pageConfig[langCode] || pageConfig.en;
  const chrome = UI_CHROME[langCode] || UI_CHROME.en;
  const faqs = FAQ_ITEMS[langCode] || FAQ_ITEMS.en;
  const homePath = buildPagePath(langCode);
  const faqPath = buildPagePath(langCode, "faq");
  const ogImage = pageConfig.screenshot || "/screenshots/resources.jpg";

  const howToJsonLd = buildHowToJsonLd(langCode, topicSlug);
  const jsonLdBlocks = [
    buildSoftwareJsonLd(langCode),
    buildBreadcrumbJsonLd(langCode, topicSlug, content.h1),
    buildFaqJsonLd(langCode),
    ...(howToJsonLd ? [howToJsonLd] : []),
  ];
  const headSeo = buildHeadSeoBlock({
    langCode,
    topicSlug,
    title: content.title,
    description: content.description,
    keywords: content.keywords,
    ogImage,
    jsonLdBlocks,
  });

  const langMenuLinks = SEO_LANGS.map((l) => {
    const active = l.code === lang.code;
    const href = buildPagePath(l.code, topicSlug);
    return `<a class="lang-option${active ? " active" : ""}" href="${href}" hreflang="${l.hreflang}">
      <span class="lang-pill-code">${l.badge}</span>
      <span class="lang-name">${l.label}</span>
      <span class="lang-check">✓</span>
    </a>`;
  }).join("");

  const bulletsHtml =
    content.bullets && content.bullets.length > 0
      ? `<div class="guide-grid">
          ${content.bullets
            .map((b, idx) => {
              const parts = b.split(/[:：]/);
              const heading = parts.length > 1 ? parts[0] : "";
              const body = parts.length > 1 ? parts.slice(1).join(":") : b;
              return `<article class="guide-card">
                <div class="guide-num">0${idx + 1}</div>
                ${heading ? `<h2>${escapeHtml(heading.trim())}</h2>` : ""}
                <p>${escapeHtml(body.trim())}</p>
              </article>`;
            })
            .join("")}
        </div>`
      : "";

  const gk = GATEKEEPER_UI[langCode] || GATEKEEPER_UI.en;
  const gatekeeperVisualHtml = `<div class="gk-wrap">
    <div class="gk-dialog" aria-label="${escapeHtml(gk.alertTitle)}">
      <div class="gk-help">?</div>
      <div class="gk-icon" aria-hidden="true">
        <svg width="56" height="56" viewBox="0 0 64 64" fill="none">
          <path d="M12 24L32 10L52 24V52C52 54.2 50.2 56 48 56H16C13.8 56 12 54.2 12 52V24Z" fill="#B8C0CC" stroke="#8C96A5" stroke-width="2"/>
          <circle cx="32" cy="36" r="11" fill="#525B68"/>
          <circle cx="32" cy="36" r="5" fill="#9AA4B2"/>
          <path d="M45 31L59 54C59.8 55.3 58.9 57 57.3 57H32.7C31.1 57 30.2 55.3 31 54L45 31Z" fill="#F5BE18" stroke="#D99A00" stroke-width="2"/>
          <rect x="43.7" y="40" width="2.6" height="8" rx="1.3" fill="#FFFFFF"/>
          <circle cx="45" cy="51.5" r="1.6" fill="#FFFFFF"/>
        </svg>
      </div>
      <div class="gk-title">${escapeHtml(gk.alertTitle)}</div>
      <div class="gk-body">${escapeHtml(gk.alertBody)}</div>
      <div class="gk-btns">
        <span class="gk-btn gk-btn-done">${escapeHtml(gk.btnDone)}</span>
        <span class="gk-btn gk-btn-trash">${escapeHtml(gk.btnTrash)}</span>
      </div>
      <div class="gk-hint">↑ ${escapeHtml(gk.clickHint)}</div>
    </div>
    <div class="gk-steps">
      <div class="gk-method-title">${escapeHtml(gk.method1Title)}</div>
      <ol class="gk-ol">
        ${gk.method1Steps.map((s) => `<li>${s}</li>`).join("")}
      </ol>
      <div class="gk-method-title" style="margin-top:14px;">${escapeHtml(gk.method2Title)}</div>
      <div class="gk-cmd">
        <code>xattr -cr /Applications/PopMac.app &amp;&amp; open /Applications/PopMac.app</code>
        <button type="button" class="gk-copy" onclick="navigator.clipboard?.writeText('xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app');this.textContent='${escapeHtml(gk.copied)}';setTimeout(()=>this.textContent='${escapeHtml(gk.copy)}',1500);">${escapeHtml(gk.copy)}</button>
      </div>
    </div>
  </div>`;

  const faqHtml = `<section class="faq-section" id="faq">
    <div class="section-head">
      <h2>${escapeHtml(chrome.faqSectionTitle)}</h2>
      <p>${escapeHtml(chrome.faqSectionSub)}</p>
    </div>
    <div class="faq-list">
      ${faqs
        .map(
          (item, i) => `<details class="faq-item"${i === 0 ? " open" : ""}>
            <summary>${escapeHtml(item.q)}</summary>
            ${item.kind === "gatekeeper" ? gatekeeperVisualHtml : `<p>${escapeHtml(item.a)}</p>`}
          </details>`
        )
        .join("")}
    </div>
  </section>`;

  const comparisonHtml =
    topicSlug === "cleanmymac-alternative"
      ? (() => {
          const cmp = langCode === "zh" || langCode === "zh-Hant" ? COMPARISON_MATRIX.zh : COMPARISON_MATRIX.en;
          return `<section class="cmp-section">
            <div class="section-head">
              <h2>${escapeHtml(cmp.title)}</h2>
            </div>
            <div class="cmp-table-wrap">
              <table class="cmp-table">
                <thead>
                  <tr>${cmp.headers.map((h, i) => `<th class="${i === 1 ? "cmp-hl" : ""}">${escapeHtml(h)}</th>`).join("")}</tr>
                </thead>
                <tbody>
                  ${cmp.rows
                    .map(
                      (row) =>
                        `<tr>${row
                          .map((cell, i) => `<td class="${i === 0 ? "cmp-feat" : i === 1 ? "cmp-hl" : ""}">${escapeHtml(cell)}</td>`)
                          .join("")}</tr>`
                    )
                    .join("")}
                </tbody>
              </table>
            </div>
          </section>`;
        })()
      : "";

  const relatedHtml = `<section class="related-section">
    <div class="section-head">
      <h2>${escapeHtml(chrome.allGuides)}</h2>
    </div>
    <div class="related-grid">
      ${TOPIC_SLUGS.filter((s) => s !== topicSlug)
        .map((s) => {
          const t = TOPIC_PAGES[s][langCode] || TOPIC_PAGES[s].en;
          return `<a class="related-card" href="${buildPagePath(langCode, s)}">
            <span class="related-badge">${escapeHtml(t.badge)}</span>
            <h3>${escapeHtml(t.h1)}</h3>
            <p>${escapeHtml(t.description)}</p>
            <span class="related-more">${escapeHtml(chrome.readGuide)}</span>
          </a>`;
        })
        .join("")}
    </div>
  </section>`;

  const footerTopics = TOPIC_SLUGS.map((s) => {
    const t = TOPIC_PAGES[s][langCode] || TOPIC_PAGES[s].en;
    return `<a href="${buildPagePath(langCode, s)}">${escapeHtml(t.badge)}</a>`;
  }).join("");

  return `<!DOCTYPE html>
<html lang="${lang.htmlLang}">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>${escapeHtml(content.title)}</title>
  <meta name="description" content="${escapeHtml(content.description)}" />
  <link rel="icon" type="image/svg+xml" href="/favicon.svg" />
${headSeo}
  <style>
    :root {
      --primary: #08b873;
      --primary-dark: #00945c;
      --primary-deep: #007a4b;
      --primary-tint: #ebfcf5;
      --primary-border: #b8eed7;
      --bg: #f5f7fa;
      --surface: #ffffff;
      --border: #e5eaf0;
      --text: #1c242e;
      --text-2: #5b6778;
      --text-3: #8c98a9;
      --shadow-sm: 0 2px 10px rgba(15, 33, 25, 0.05);
      --shadow-lg: 0 24px 60px rgba(10, 42, 28, 0.12);
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    html, body { overflow-x: clip; max-width: 100%; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", "PingFang SC", sans-serif;
      background: var(--bg);
      color: var(--text);
      line-height: 1.65;
      -webkit-font-smoothing: antialiased;
    }
    a { color: inherit; text-decoration: none; }
    .container { max-width: 1120px; margin: 0 auto; padding: 0 24px; }
    header {
      position: sticky; top: 0; z-index: 50;
      background: rgba(255, 255, 255, 0.84);
      backdrop-filter: blur(18px);
      -webkit-backdrop-filter: blur(18px);
      border-bottom: 1px solid var(--border);
    }
    .nav { height: 68px; display: flex; align-items: center; justify-content: space-between; gap: 16px; }
    .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; font-size: 19px; letter-spacing: -0.02em; flex-shrink: 0; }
    .brand img { width: 34px; height: 34px; border-radius: 9px; box-shadow: 0 4px 12px rgba(3, 184, 115, 0.28); }
    .nav-links { display: flex; align-items: center; gap: 28px; color: var(--text-2); font-size: 14px; font-weight: 500; }
    .nav-links a:hover, .nav-links a.active { color: var(--primary-dark); }
    .nav-links a.active { font-weight: 700; }
    .nav-actions { display: flex; align-items: center; gap: 10px; }
    .btn {
      display: inline-flex; align-items: center; justify-content: center; gap: 8px;
      border-radius: 12px; font-weight: 600; font-size: 15px; padding: 12px 22px; border: none; cursor: pointer;
    }
    .btn-sm { padding: 8px 16px; font-size: 13px; border-radius: 10px; }
    .btn-primary { background: linear-gradient(135deg, #09c47b, #00995d); color: #fff; box-shadow: 0 8px 20px rgba(8, 184, 115, 0.28); }
    .btn-secondary { background: #fff; color: var(--text); border: 1px solid var(--border); }
    .lang-switcher { position: relative; }
    .lang-btn {
      display: inline-flex; align-items: center; gap: 6px; border: 1px solid var(--border);
      background: #fff; color: var(--text); padding: 6px 11px; border-radius: 999px; font-size: 13px; font-weight: 600; cursor: pointer;
      transition: all 0.15s ease;
    }
    .lang-btn:hover, .lang-switcher.open .lang-btn { border-color: var(--primary); color: var(--primary-dark); background: var(--primary-tint); }
    .lang-chevron { transition: transform 0.16s ease; }
    .lang-switcher.open .lang-chevron { transform: rotate(180deg); }
    .lang-menu {
      position: absolute; top: calc(100% + 10px); right: 0; width: 224px; background: #fff;
      border: 1px solid var(--border); border-radius: 16px; padding: 10px 8px 8px; box-shadow: 0 18px 46px rgba(10, 42, 28, 0.16);
      display: none; z-index: 90;
    }
    .lang-menu-title { font-size: 12px; font-weight: 600; color: var(--text-3); padding: 2px 10px 8px; }
    .lang-switcher.open .lang-menu { display: block; }
    .lang-option {
      display: flex; align-items: center; gap: 10px; padding: 8px 10px; border-radius: 11px; font-size: 14px; font-weight: 600;
    }
    .lang-option:hover { background: #f4f7fa; }
    .lang-option.active { background: var(--primary-tint); color: var(--primary-dark); font-weight: 700; }
    .lang-pill-code { min-width: 44px; text-align: center; font-size: 11.5px; font-weight: 700; padding: 3px 7px; border-radius: 7px; background: #eef2f6; color: var(--text-2); }
    .lang-option.active .lang-pill-code { background: var(--primary); color: #fff; }
    .lang-name { flex: 1; }
    .lang-check { color: var(--primary); opacity: 0; font-weight: 800; font-size: 15px; }
    .lang-option.active .lang-check { opacity: 1; }
    .account-pill {
      display: inline-flex; align-items: center; gap: 7px; padding: 6px 12px; border-radius: 999px;
      border: 1px solid var(--primary-border); background: var(--primary-tint); color: var(--primary-deep);
      font-size: 13px; font-weight: 600; cursor: pointer; max-width: 240px;
    }
    #authNavText { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; display: block; }
    .hero { padding: 56px 0 36px; background: radial-gradient(circle at 50% -10%, rgba(8, 184, 115, 0.14), transparent 62%); }
    .breadcrumb { font-size: 13px; color: var(--text-2); margin-bottom: 16px; display: flex; gap: 8px; align-items: center; }
    .breadcrumb a:hover { color: var(--primary-dark); }
    .badge {
      display: inline-flex; align-items: center; gap: 6px; padding: 5px 13px; border-radius: 999px;
      background: var(--primary-tint); border: 1px solid var(--primary-border); color: var(--primary-deep); font-size: 12.5px; font-weight: 700; margin-bottom: 14px;
    }
    h1 { font-size: clamp(28px, 4.2vw, 44px); line-height: 1.18; letter-spacing: -0.025em; font-weight: 800; margin-bottom: 16px; max-width: 860px; }
    .lead { font-size: 17px; color: var(--text-2); max-width: 780px; margin-bottom: 24px; }
    .cta-row { display: flex; flex-wrap: wrap; gap: 12px; margin-bottom: 32px; }
    .shot-box { border-radius: 18px; overflow: hidden; border: 1px solid var(--border); box-shadow: var(--shadow-lg); background: #fff; margin-bottom: 44px; }
    .shot-box img { width: 100%; display: block; height: auto; }
    .guide-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 18px; margin-bottom: 52px; }
    .guide-card { background: #fff; border: 1px solid var(--border); border-radius: 16px; padding: 24px; box-shadow: var(--shadow-sm); }
    .guide-num { font-size: 12px; font-weight: 800; color: var(--primary-dark); background: var(--primary-tint); display: inline-block; padding: 3px 9px; border-radius: 999px; margin-bottom: 10px; }
    .guide-card h2 { font-size: 17px; margin-bottom: 8px; }
    .guide-card p { font-size: 14.5px; color: var(--text-2); }
    .section-head { margin-bottom: 24px; }
    .section-head h2 { font-size: 26px; font-weight: 800; margin-bottom: 6px; }
    .section-head p { color: var(--text-2); font-size: 15px; }
    .faq-section { margin-bottom: 56px; }
    .faq-list { display: flex; flex-direction: column; gap: 12px; }
    .faq-item { background: #fff; border: 1px solid var(--border); border-radius: 14px; padding: 16px 20px; box-shadow: var(--shadow-sm); }
    .faq-item summary { font-weight: 700; font-size: 15.5px; cursor: pointer; list-style: none; display: flex; justify-content: space-between; gap: 12px; align-items: center; }
    .faq-item summary::after { content: "+"; color: var(--primary-dark); font-size: 20px; font-weight: 700; flex-shrink: 0; }
    .faq-item[open] summary::after { content: "−"; }
    .faq-item p { margin-top: 12px; font-size: 14.5px; color: var(--text-2); line-height: 1.7; }
    .gk-wrap { display: grid; grid-template-columns: 270px 1fr; gap: 20px; align-items: start; margin-top: 14px; }
    .gk-dialog {
      position: relative; background: #f6f7f9; border: 1px solid #dcdfe6; border-radius: 20px;
      padding: 18px 16px 14px; box-shadow: 0 12px 28px rgba(15, 23, 42, 0.12);
    }
    .gk-help {
      position: absolute; top: 12px; right: 12px; width: 22px; height: 22px; border-radius: 50%;
      background: #e5e7eb; color: #4b5563; font-size: 12px; font-weight: 700; display: flex; align-items: center; justify-content: center;
    }
    .gk-icon { margin-bottom: 8px; }
    .gk-title { font-size: 14.5px; font-weight: 800; color: #111827; margin-bottom: 6px; }
    .gk-body { font-size: 12px; color: #374151; line-height: 1.48; margin-bottom: 14px; }
    .gk-btns { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
    .gk-btn { text-align: center; font-size: 12px; font-weight: 700; padding: 6px 8px; border-radius: 999px; }
    .gk-btn-done { background: #ffffff; color: #007a4b; border: 2px solid #08b873; box-shadow: 0 0 0 3px rgba(8, 184, 115, 0.18); }
    .gk-btn-trash { background: #2b7df7; color: #fff; opacity: 0.48; text-decoration: line-through; }
    .gk-hint { margin-top: 8px; font-size: 11.5px; font-weight: 700; color: #00945c; }
    .gk-method-title { font-size: 13.5px; font-weight: 800; color: var(--text); margin-bottom: 6px; }
    .gk-ol { padding-left: 18px; font-size: 13.5px; color: var(--text-2); display: flex; flex-direction: column; gap: 6px; }
    .gk-cmd {
      display: flex; align-items: center; justify-content: space-between; gap: 10px;
      background: #141c24; color: #e6f4ee; border-radius: 10px; padding: 10px 12px;
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 12px; overflow-x: auto;
    }
    .gk-copy {
      background: rgba(255,255,255,0.14); color: #fff; border: none; border-radius: 7px;
      padding: 5px 10px; font-size: 11.5px; font-weight: 600; cursor: pointer; white-space: nowrap;
    }
    .gk-copy:hover { background: var(--primary); }
    @media (max-width: 720px) { .gk-wrap { grid-template-columns: 1fr; } }
    .related-section { margin-bottom: 64px; }
    .related-grid { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; }
    .related-card {
      background: #fff; border: 1px solid var(--border); border-radius: 16px; padding: 20px;
      display: flex; flex-direction: column; gap: 8px; box-shadow: var(--shadow-sm); transition: border-color 0.15s ease, transform 0.15s ease;
    }
    .related-card:hover { border-color: var(--primary); transform: translateY(-2px); }
    .related-badge { font-size: 11.5px; font-weight: 700; color: var(--primary-deep); background: var(--primary-tint); padding: 3px 9px; border-radius: 999px; width: fit-content; }
    .related-card h3 { font-size: 15.5px; line-height: 1.35; }
    .related-card p { font-size: 13px; color: var(--text-2); flex: 1; }
    .related-more { font-size: 13px; font-weight: 700; color: var(--primary-dark); }
    .cmp-section { margin-bottom: 52px; }
    .cmp-table-wrap { overflow-x: auto; background: #fff; border: 1px solid var(--border); border-radius: 16px; box-shadow: var(--shadow-sm); }
    .cmp-table { width: 100%; border-collapse: collapse; font-size: 13.5px; min-width: 640px; }
    .cmp-table th, .cmp-table td { padding: 13px 16px; text-align: left; border-bottom: 1px solid var(--border); }
    .cmp-table thead th { font-size: 13px; font-weight: 800; color: var(--text); background: #f8fafc; }
    .cmp-table tbody tr:last-child td { border-bottom: none; }
    .cmp-table .cmp-feat { font-weight: 700; color: var(--text); }
    .cmp-table .cmp-hl { background: #ebfcf5; color: #007a4b; font-weight: 700; }
    .cmp-table thead th.cmp-hl { background: #08b873; color: #fff; }
    footer { border-top: 1px solid var(--border); padding: 30px 0 42px; font-size: 13px; color: var(--text-2); }
    .footer-inner { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 14px; }
    .footer-links { display: flex; flex-wrap: wrap; gap: 16px; }
    .footer-links a:hover { color: var(--primary-dark); }
    @media (max-width: 900px) {
      .nav-links { display: none; }
      .guide-grid, .related-grid { grid-template-columns: 1fr; }
    }
    @media (max-width: 640px) {
      .container { padding: 0 16px; }
      .nav { height: 60px; gap: 8px; }
      .brand { font-size: 17px; gap: 8px; }
      .brand img { width: 30px; height: 30px; }
      .nav-actions { gap: 6px; min-width: 0; }
      .lang-btn { padding: 5px 9px; font-size: 12px; }
      .account-pill { max-width: 150px; padding: 5px 10px; font-size: 12px; }
      .hero { padding: 36px 0 26px; }
      .cta-row { flex-direction: column; align-items: stretch; }
      .cta-row .btn { width: 100%; }
      .lang-menu { width: min(224px, calc(100vw - 24px)); }
      .gk-cmd { max-width: 100%; }
      .gk-cmd code { min-width: 0; overflow-x: auto; }
    }
  </style>
</head>
<body>
  <header>
    <div class="container nav">
      <a class="brand" href="${homePath}">
        <img src="/favicon.svg" alt="PopMac Logo" />
        <span>PopMac</span>
      </a>
      <nav class="nav-links">
        <a href="${buildPagePath(langCode, "clean-mac-storage")}" class="${topicSlug === "clean-mac-storage" || topicSlug === "mac-app-uninstaller" || topicSlug === "mac-security-audit" ? "active" : ""}">${escapeHtml(chrome.features)}</a>
        <a href="${buildPagePath(langCode, "ai-mac-cleaner")}" class="${topicSlug === "ai-mac-cleaner" ? "active" : ""}">${escapeHtml(chrome.ai)}</a>
        <a href="${buildPagePath(langCode, "mac-monitor")}" class="${topicSlug === "mac-monitor" ? "active" : ""}">${escapeHtml(chrome.monitor)}</a>
        <a href="${homePath}#pricing" class="${topicSlug === "cleanmymac-alternative" ? "active" : ""}">${escapeHtml(chrome.pricing)}</a>
        <a href="${faqPath}" class="${topicSlug === "faq" ? "active" : ""}">${escapeHtml(chrome.faq)}</a>
        <a href="https://github.com/duzhenxun/PopMac" target="_blank" rel="noopener">GitHub</a>
      </nav>
      <div class="nav-actions">
        <div class="lang-switcher" id="langSwitcher">
          <button class="lang-btn" type="button" aria-haspopup="listbox" onclick="event.stopPropagation();document.getElementById('langSwitcher').classList.toggle('open')">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <circle cx="12" cy="12" r="10"></circle>
              <line x1="2" y1="12" x2="22" y2="12"></line>
              <path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"></path>
            </svg>
            <span>${lang.badge}</span>
            <svg class="lang-chevron" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <polyline points="6 9 12 15 18 9"></polyline>
            </svg>
          </button>
          <div class="lang-menu" role="listbox">
            <div class="lang-menu-title">${escapeHtml(chrome.langMenuTitle)}</div>
            ${langMenuLinks}
          </div>
        </div>
        <a class="account-pill" id="authNavBtn" href="${homePath}#pricing">
          <span id="authNavText">${escapeHtml(chrome.login)}</span>
        </a>
      </div>
    </div>
  </header>

  <main class="container">
    <section class="hero">
      <nav class="breadcrumb" aria-label="Breadcrumb">
        <a href="${homePath}">PopMac ${escapeHtml(chrome.home)}</a>
        <span>/</span>
        <span>${escapeHtml(content.badge)}</span>
      </nav>
      <div class="badge">✦ ${escapeHtml(content.badge)}</div>
      <h1>${escapeHtml(content.h1)}</h1>
      <p class="lead">${escapeHtml(content.lead)}</p>
      <div class="cta-row">
        <a class="btn btn-primary" href="/releases/latest/PopMac.dmg">⬇ ${escapeHtml(chrome.downloadCta)}</a>
        <a class="btn btn-secondary" href="${homePath}">${escapeHtml(chrome.backHome)}</a>
      </div>
    </section>

    <div class="shot-box">
      <img src="${ogImage}" alt="${escapeHtml(content.h1)}" loading="eager" />
    </div>

    ${bulletsHtml}
    ${comparisonHtml}
    ${faqHtml}
    ${relatedHtml}
  </main>

  <footer>
    <div class="container footer-inner">
      <div>© ${new Date().getUTCFullYear()} PopMac · popmac.app</div>
      <div class="footer-links">
        <a href="${homePath}">${escapeHtml(chrome.home)}</a>
        ${footerTopics}
        <a href="/releases/latest/PopMac.dmg">DMG</a>
      </div>
    </div>
  </footer>
  <script>
    document.addEventListener("click", (e) => {
      const sw = document.getElementById("langSwitcher");
      if (sw && !sw.contains(e.target)) sw.classList.remove("open");
    });
    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape") document.getElementById("langSwitcher")?.classList.remove("open");
    });
    fetch("/api/auth/me", { cache: "no-store" })
      .then((r) => (r.ok ? r.json() : null))
      .then((data) => {
        if (!data || !data.authenticated || !data.user) return;
        const u = data.user;
        const shortName = u.displayName ? u.displayName.slice(0, 14) : (u.email || "").split("@")[0];
        const tpl = u.isLifetimeMember ? ${JSON.stringify(chrome.lifetimeNav)} : ${JSON.stringify(chrome.trialNav)};
        const text = tpl.replaceAll("{name}", shortName).replaceAll("{n}", String(u.trialRemaining ?? 0));
        const el = document.getElementById("authNavText");
        if (el) el.textContent = text;
      })
      .catch(() => {});
  </script>
</body>
</html>`;
}

export async function onRequest(context) {
  const { request, env, next } = context;
  if (request.method !== "GET" && request.method !== "HEAD") {
    return next();
  }

  const url = new URL(request.url);
  const path = url.pathname;

  // Fast passthrough for APIs, downloads, admin, desktop auth, and static assets
  if (
    path.startsWith("/api/") ||
    path.startsWith("/releases/") ||
    path.startsWith("/admin") ||
    path.startsWith("/auth") ||
    path.startsWith("/screenshots/") ||
    path.includes(".")
  ) {
    return next();
  }

  const route = parseLocalizedRoute(path);
  if (!route) {
    return next();
  }

  if (route.kind === "redirect" && route.redirect) {
    const dest = new URL(route.redirect, url.origin);
    dest.search = url.search;
    return Response.redirect(dest.toString(), 301);
  }

  if (route.kind === "topic") {
    const html = renderTopicPageHtml(route.langCode, route.topicSlug);
    return new Response(html, {
      status: 200,
      headers: {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "public, max-age=300",
        "X-Content-Type-Options": "nosniff",
        "X-Frame-Options": "SAMEORIGIN",
        "Referrer-Policy": "strict-origin-when-cross-origin",
        "Cross-Origin-Opener-Policy": "same-origin-allow-popups",
      },
    });
  }

  // Localized Home Page: stream /index.html through HTMLRewriter for true SSR SEO
  const assetUrl = new URL("/index.html", url.origin);
  const baseRes = await env.ASSETS.fetch(new Request(assetUrl.toString(), { method: "GET" }));
  if (!baseRes.ok) return next();

  const lang = LANG_BY_CODE[route.langCode] || LANG_BY_CODE.en;
  const seo = HOME_SEO[route.langCode] || HOME_SEO.en;
  const headSeo = buildHeadSeoBlock({
    langCode: route.langCode,
    topicSlug: "",
    title: seo.title,
    description: seo.description,
    keywords: seo.keywords,
    ogImage: "/screenshots/resources.jpg",
    jsonLdBlocks: [buildSoftwareJsonLd(route.langCode), buildFaqJsonLd(route.langCode)],
  });

  const rewritten = new HTMLRewriter()
    .on("html", {
      element(el) {
        el.setAttribute("lang", lang.htmlLang);
      },
    })
    .on("title", {
      element(el) {
        el.setInnerContent(seo.title);
      },
    })
    .on('meta[name="description"]', {
      element(el) {
        el.setAttribute("content", seo.description);
      },
    })
    .on("head", {
      element(el) {
        el.append(`\n${headSeo}\n`, { html: true });
      },
    })
    .on('[data-i18n="hero.title1"]', {
      element(el) {
        el.setInnerContent(seo.heroTitle1);
      },
    })
    .on('[data-i18n="hero.title2"]', {
      element(el) {
        el.setInnerContent(seo.heroTitle2);
      },
    })
    .on('[data-i18n="hero.sub"]', {
      element(el) {
        el.setInnerContent(seo.heroSub);
      },
    })
    .on('[data-i18n="feat.title"]', {
      element(el) {
        el.setInnerContent(seo.featTitle);
      },
    })
    .on('[data-i18n="price.title"]', {
      element(el) {
        el.setInnerContent(seo.priceTitle);
      },
    })
    .transform(baseRes);

  const headers = new Headers(rewritten.headers);
  headers.set("Content-Type", "text/html; charset=utf-8");
  headers.set("Cache-Control", "public, max-age=300");
  headers.set("Cross-Origin-Opener-Policy", "same-origin-allow-popups");
  return new Response(rewritten.body, { status: 200, headers });
}
