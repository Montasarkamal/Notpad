"use client";

import { useEffect, useState } from "react";

type Locale = "ar" | "en" | "pt";

const featureStyle = [
  { icon: "</>", tone: "cyan" },
  { icon: "◫", tone: "violet" },
  { icon: "↔", tone: "amber" },
  { icon: "⌁", tone: "green" },
  { icon: "⌄", tone: "pink" },
  { icon: "±", tone: "blue" },
];

const copy = {
  ar: {
    dir: "rtl" as const,
    languageName: "العربية",
    navLabel: "التنقل الرئيسي",
    nav: ["المزايا", "المعاينة", "المطوّر"],
    download: "تنزيل",
    native: "تطبيق أصلي لنظام macOS",
    headline: ["فكرتك تستحق", "محررًا أسرع."],
    lead: "محرر نصوص وأكواد حديث للماك يجمع السرعة والبساطة والمعاينة الحيّة، مع دعم حقيقي للعربية والملفات الكبيرة.",
    downloadMac: "تنزيل للماك",
    version: "الإصدار 1.6.0 · Build 19",
    discover: "اكتشف المزايا",
    requirements: ["macOS 14 أو أحدث", "Apple Silicon", "حجم التنزيل 2 MB"],
    preview: {
      title: "معاينة HTML",
      live: "مباشر",
      miniLinks: "المزايا  ·  تنزيل",
      pill: "محرر للماك",
      heading: "اكتب بلا حدود.",
      text: "سريع. بسيط. صُنع لك.",
      button: "ابدأ الآن",
      status: "السطر 9، العمود 7",
      instant: "فتح فوري",
      livePreview: "معاينة حيّة",
    },
    trustTitle: "كل ما تحتاجه. بدون ازدحام.",
    trust: ["تبويبات متعددة", "حفظ تلقائي", "استعادة الجلسة", "بحث واستبدال"],
    featureLabel: "مصمم للعمل الحقيقي",
    featureHeading: ["التفاصيل الصغيرة،", "تصنع تجربة كبيرة."],
    featureIntro:
      "من أول ملف تفتحه إلى مشروعك الكبير، يمنحك MNDPad Mac الأدوات التي تحتاجها في واجهة هادئة لا تقف بينك وبين الكود.",
    features: [
      ["تلوين ذكي للكود", "تعرف تلقائي على HTML وCSS وJavaScript وPython وSwift والمزيد، مع إمكانية اختيار اللغة يدويًا."],
      ["معاينة حيّة", "شاهد نتيجة ملفات HTML وMarkdown فورًا بجوار الكود، وانتقل من العنصر إلى مصدره بنقرة واحدة."],
      ["العربية واللاتينية", "اتجاه ذكي لكل فقرة لعرض النصوص المختلطة بوضوح، مع واجهة عربية وإنجليزية وبرتغالية."],
      ["خفيف مع الملفات الكبيرة", "التحميل والحفظ خارج واجهة المستخدم، وفهرسة أسطر تدريجية لتبقى الكتابة والتمرير بسلاسة."],
      ["طيّ الكتل البرمجية", "رتّب مساحة العمل بطي الأقسام والدوال والوسوم مباشرة من هامش أرقام الأسطر."],
      ["تتبّع التعديلات", "مؤشرات واضحة للأسطر المضافة والمعدلة والمحذوفة منذ آخر حفظ."],
    ],
    languageLabel: "لغة النص ليست عائقًا",
    languageHeading: "العربية والإنجليزية، في السطر نفسه.",
    languageText:
      "يعالج MNDPad Mac اتجاه كل فقرة على حدة، لتظل الأكواد والكلمات العربية وعلامات الترقيم في مواضعها الطبيعية.",
    ready: "جاهز للكتابة؟",
    finalHeading: "افتح ملفك التالي في مكانه الصحيح.",
    finalText: "حمّل MNDPad Mac وابدأ فورًا. لا تسجيل ولا إعداد معقد.",
    finalDownload: "تنزيل MNDPad Mac",
    free: "مجاني · الإصدار 1.6.0",
    iconAlt: "أيقونة MNDPad Mac",
    developed: "صُمم وطُوّر بواسطة",
    rights: "© 2026 جميع الحقوق محفوظة.",
    codeHeading: "اكتب بلا حدود.",
    codeText: "محرر صُمم للماك.",
  },
  en: {
    dir: "ltr" as const,
    languageName: "English",
    navLabel: "Main navigation",
    nav: ["Features", "Preview", "Developer"],
    download: "Download",
    native: "A native macOS application",
    headline: ["Your ideas deserve", "a faster editor."],
    lead: "A modern text and code editor for Mac that combines speed, simplicity, and live preview—with genuine support for multilingual text and large files.",
    downloadMac: "Download for Mac",
    version: "Version 1.6.0 · Build 19",
    discover: "Explore features",
    requirements: ["macOS 14 or later", "Apple Silicon", "2 MB download"],
    preview: {
      title: "HTML Preview",
      live: "Live",
      miniLinks: "Features  ·  Download",
      pill: "Editor for Mac",
      heading: "Write without limits.",
      text: "Fast. Simple. Made for you.",
      button: "Start now",
      status: "Line 9, Column 7",
      instant: "Instant open",
      livePreview: "Live preview",
    },
    trustTitle: "Everything you need. Nothing in the way.",
    trust: ["Multiple tabs", "Autosave", "Session restore", "Find and replace"],
    featureLabel: "Built for real work",
    featureHeading: ["Small details.", "A remarkable experience."],
    featureIntro:
      "From your first file to your largest project, MNDPad Mac gives you the tools you need in a calm interface that never gets between you and your code.",
    features: [
      ["Smart syntax highlighting", "Automatic support for HTML, CSS, JavaScript, Python, Swift, and more—with manual language selection when you need it."],
      ["Live preview", "See HTML and Markdown output beside your code, then jump from a preview element directly to its source."],
      ["Arabic and Latin text", "Smart paragraph direction keeps mixed-language text clear, with Arabic, English, and Portuguese interfaces."],
      ["Lightweight on large files", "Background loading, saving, and incremental line indexing keep editing and scrolling responsive."],
      ["Code folding", "Clear your workspace by folding sections, functions, and tags directly from the line-number gutter."],
      ["Change tracking", "Clear indicators show lines added, modified, or deleted since your last save."],
    ],
    languageLabel: "Language should never get in the way",
    languageHeading: "Arabic and English, on the same line.",
    languageText:
      "MNDPad Mac handles each paragraph independently, keeping code, Arabic words, and punctuation exactly where they belong.",
    ready: "Ready to write?",
    finalHeading: "Open your next file where it belongs.",
    finalText: "Download MNDPad Mac and start immediately. No account and no complicated setup.",
    finalDownload: "Download MNDPad Mac",
    free: "Free · Version 1.6.0",
    iconAlt: "MNDPad Mac icon",
    developed: "Designed and developed by",
    rights: "© 2026 All rights reserved.",
    codeHeading: "Write without limits.",
    codeText: "An editor made for Mac.",
  },
  pt: {
    dir: "ltr" as const,
    languageName: "Português",
    navLabel: "Navegação principal",
    nav: ["Recursos", "Prévia", "Desenvolvedor"],
    download: "Baixar",
    native: "Um aplicativo nativo para macOS",
    headline: ["Suas ideias merecem", "um editor mais rápido."],
    lead: "Um editor moderno de texto e código para Mac que combina velocidade, simplicidade e pré-visualização ao vivo, com suporte real a textos multilíngues e arquivos grandes.",
    downloadMac: "Baixar para Mac",
    version: "Versão 1.6.0 · Build 19",
    discover: "Conheça os recursos",
    requirements: ["macOS 14 ou posterior", "Apple Silicon", "Download de 2 MB"],
    preview: {
      title: "Prévia de HTML",
      live: "Ao vivo",
      miniLinks: "Recursos  ·  Baixar",
      pill: "Editor para Mac",
      heading: "Escreva sem limites.",
      text: "Rápido. Simples. Feito para você.",
      button: "Começar agora",
      status: "Linha 9, Coluna 7",
      instant: "Abertura instantânea",
      livePreview: "Prévia ao vivo",
    },
    trustTitle: "Tudo o que você precisa. Sem distrações.",
    trust: ["Várias abas", "Salvamento automático", "Restauração da sessão", "Localizar e substituir"],
    featureLabel: "Feito para o trabalho real",
    featureHeading: ["Pequenos detalhes.", "Uma grande experiência."],
    featureIntro:
      "Do primeiro arquivo ao maior projeto, o MNDPad Mac oferece as ferramentas certas em uma interface tranquila que não fica entre você e o código.",
    features: [
      ["Realce inteligente de sintaxe", "Suporte automático a HTML, CSS, JavaScript, Python, Swift e mais, com seleção manual da linguagem quando necessário."],
      ["Prévia ao vivo", "Veja o resultado de HTML e Markdown ao lado do código e salte de um elemento visual diretamente para sua origem."],
      ["Árabe e texto latino", "A direção inteligente por parágrafo mantém textos mistos claros, com interfaces em árabe, inglês e português."],
      ["Leve com arquivos grandes", "Carregamento, salvamento e indexação incremental mantêm a edição e a rolagem responsivas."],
      ["Recolhimento de código", "Organize o espaço recolhendo seções, funções e tags diretamente na margem dos números de linha."],
      ["Acompanhamento de alterações", "Indicadores claros mostram as linhas adicionadas, modificadas ou excluídas desde o último salvamento."],
    ],
    languageLabel: "O idioma nunca deve atrapalhar",
    languageHeading: "Árabe e inglês, na mesma linha.",
    languageText:
      "O MNDPad Mac trata cada parágrafo separadamente, mantendo código, palavras árabes e pontuação exatamente no lugar certo.",
    ready: "Pronto para escrever?",
    finalHeading: "Abra seu próximo arquivo no lugar certo.",
    finalText: "Baixe o MNDPad Mac e comece agora. Sem conta e sem configuração complicada.",
    finalDownload: "Baixar MNDPad Mac",
    free: "Grátis · Versão 1.6.0",
    iconAlt: "Ícone do MNDPad Mac",
    developed: "Criado e desenvolvido por",
    rights: "© 2026 Todos os direitos reservados.",
    codeHeading: "Escreva sem limites.",
    codeText: "Um editor feito para Mac.",
  },
};

const languageOptions: { code: Locale; short: string; label: string }[] = [
  { code: "ar", short: "AR", label: "العربية" },
  { code: "en", short: "EN", label: "English" },
  { code: "pt", short: "PT", label: "Português" },
];

function codeLines(locale: Locale) {
  const t = copy[locale];
  return [
    ["pink", "<!DOCTYPE html>"],
    ["muted", `<html lang="${locale}" dir="${t.dir}">`],
    ["muted", "  <head>"],
    ["cyan", '    <meta charset="UTF-8" />'],
    ["white", "    <title>MNDPad Mac</title>"],
    ["muted", "  </head>"],
    ["muted", "  <body>"],
    ["amber", '    <main class="hero">'],
    ["green", `      <h1>${t.codeHeading}</h1>`],
    ["green", `      <p>${t.codeText}</p>`],
    ["amber", "    </main>"],
    ["muted", "  </body>"],
    ["muted", "</html>"],
  ];
}

export default function Home() {
  const [locale, setLocale] = useState<Locale>("ar");
  const t = copy[locale];

  useEffect(() => {
    const saved = window.localStorage.getItem("mndpad-site-language") as Locale | null;
    if (saved && copy[saved]) {
      setLocale(saved);
      document.documentElement.lang = saved;
      document.documentElement.dir = copy[saved].dir;
    }
  }, []);

  function selectLanguage(next: Locale) {
    setLocale(next);
    window.localStorage.setItem("mndpad-site-language", next);
    document.documentElement.lang = next;
    document.documentElement.dir = copy[next].dir;
  }

  return (
    <main dir={t.dir} lang={locale}>
      <nav className="nav shell" aria-label={t.navLabel}>
        <a className="brand" href="#top" aria-label="MNDPad Mac">
          <img src="/mndpad-icon.png" alt="" width="40" height="40" />
          <span>MNDPad Mac</span>
        </a>
        <div className="navLinks">
          <a href="#features">{t.nav[0]}</a>
          <a href="#preview">{t.nav[1]}</a>
          <a href="#developer">{t.nav[2]}</a>
        </div>
        <div className="navActions">
          <div className="languageSwitcher" aria-label="Language">
            {languageOptions.map((option) => (
              <button
                key={option.code}
                type="button"
                className={locale === option.code ? "active" : ""}
                onClick={() => selectLanguage(option.code)}
                aria-label={option.label}
                aria-pressed={locale === option.code}
              >
                {option.short}
              </button>
            ))}
          </div>
          <a
            className="smallDownload"
            href="/downloads/MNDPad-Mac-1.6.0-Build-19.zip"
            download
          >
            {t.download}
            <span>↓</span>
          </a>
        </div>
      </nav>

      <section className="hero shell" id="top">
        <div className="heroCopy">
          <div className="eyebrow">
            <span className="eyebrowDot" />
            {t.native}
          </div>
          <h1>
            {t.headline[0]}
            <span>{t.headline[1]}</span>
          </h1>
          <p className="lead">{t.lead}</p>
          <div className="heroActions">
            <a
              className="primaryButton"
              href="/downloads/MNDPad-Mac-1.6.0-Build-19.zip"
              download
            >
              <span className="apple">●</span>
              {t.downloadMac}
              <small>{t.version}</small>
            </a>
            <a className="ghostButton" href="#features">
              {t.discover}
              <span>{t.dir === "rtl" ? "←" : "→"}</span>
            </a>
          </div>
          <div className="requirements">
            {t.requirements.map((requirement) => (
              <span key={requirement}>✓ {requirement}</span>
            ))}
          </div>
        </div>

        <div className="heroVisual" id="preview">
          <div className="ambient ambientOne" />
          <div className="ambient ambientTwo" />
          <div className="appWindow">
            <div className="windowBar">
              <div className="traffic">
                <span className="red" />
                <span className="yellow" />
                <span className="green" />
              </div>
              <div className="windowTitle">
                <img src="/mndpad-icon.png" alt="" width="22" height="22" />
                <span>MNDPad Mac</span>
              </div>
              <div className="windowTools">⌘ K</div>
            </div>
            <div className="tabBar">
              <div className="activeTab">
                <span className="htmlBadge">&lt;/&gt;</span>
                landing.html
                <span className="tabClose">×</span>
              </div>
              <span className="addTab">＋</span>
            </div>
            <div className="workspace">
              <div className="editorPane">
                <div className="code">
                  {codeLines(locale).map(([color, line], index) => (
                    <div className="codeLine" key={`${locale}-${index}-${line}`}>
                      <span className="lineNumber">{index + 1}</span>
                      <code className={color}>{line}</code>
                    </div>
                  ))}
                </div>
              </div>
              <div className="previewPane">
                <div className="previewToolbar">
                  <span>{t.preview.title}</span>
                  <span className="liveDot">{t.preview.live}</span>
                </div>
                <div className="previewCanvas">
                  <div className="miniNav">
                    <strong>MND</strong>
                    <span>{t.preview.miniLinks}</span>
                  </div>
                  <div className="miniContent" dir={t.dir}>
                    <div className="miniPill">{t.preview.pill}</div>
                    <h3>{t.preview.heading}</h3>
                    <p>{t.preview.text}</p>
                    <button type="button">{t.preview.button}</button>
                  </div>
                </div>
              </div>
            </div>
            <div className="status">
              <span>UTF-8</span>
              <span>LF</span>
              <span className="statusPush">HTML</span>
              <span>{t.preview.status}</span>
            </div>
          </div>
          <div className="floatingChip chipTop">
            <span>⚡</span>
            {t.preview.instant}
          </div>
          <div className="floatingChip chipBottom">
            <span>◉</span>
            {t.preview.livePreview}
          </div>
        </div>
      </section>

      <section className="trustStrip" aria-label={t.trustTitle}>
        <div className="shell trustInner">
          <p>{t.trustTitle}</p>
          <div>
            {t.trust.map((item, index) => (
              <span className="trustItem" key={item}>
                {index > 0 && <i />}
                <span>{item}</span>
              </span>
            ))}
          </div>
        </div>
      </section>

      <section className="featuresSection shell" id="features">
        <div className="sectionHeading">
          <div>
            <span className="sectionLabel">{t.featureLabel}</span>
            <h2>
              {t.featureHeading[0]}
              <br />
              <em>{t.featureHeading[1]}</em>
            </h2>
          </div>
          <p>{t.featureIntro}</p>
        </div>

        <div className="featureGrid">
          {t.features.map((feature, index) => (
            <article
              className={`featureCard ${featureStyle[index].tone}`}
              key={feature[0]}
            >
              <div className="featureIcon">{featureStyle[index].icon}</div>
              <h3>{feature[0]}</h3>
              <p>{feature[1]}</p>
              <span className="cardArrow">{t.dir === "rtl" ? "↙" : "↘"}</span>
            </article>
          ))}
        </div>
      </section>

      <section className="languages shell">
        <div className="languageVisual">
          <div className="directionCard arabicCard">
            <span>RTL</span>
            <p>مرحبًا بك في MNDPad Mac</p>
          </div>
          <div className="directionCard englishCard">
            <span>LTR</span>
            <p>Build something remarkable.</p>
          </div>
          <div className="connectionLine" />
          <div className="languageOrb">Aa<br /><b>أب</b></div>
        </div>
        <div className="languageCopy">
          <span className="sectionLabel">{t.languageLabel}</span>
          <h2>{t.languageHeading}</h2>
          <p>{t.languageText}</p>
          <div className="languageTags">
            <span>العربية</span>
            <span>English</span>
            <span>Português</span>
          </div>
        </div>
      </section>

      <section className="finalCta">
        <div className="finalGlow" />
        <div className="shell finalInner">
          <img src="/mndpad-icon.png" alt={t.iconAlt} width="112" height="112" />
          <span className="sectionLabel">{t.ready}</span>
          <h2>{t.finalHeading}</h2>
          <p>{t.finalText}</p>
          <a
            className="primaryButton finalButton"
            href="/downloads/MNDPad-Mac-1.6.0-Build-19.zip"
            download
          >
            {t.finalDownload}
            <small>{t.free}</small>
          </a>
        </div>
      </section>

      <footer className="footer shell" id="developer">
        <div className="brand">
          <img src="/mndpad-icon.png" alt="" width="34" height="34" />
          <span>MNDPad Mac</span>
        </div>
        <p>{t.developed} <strong>Montasar Kamal</strong></p>
        <p>{t.rights}</p>
      </footer>
    </main>
  );
}
