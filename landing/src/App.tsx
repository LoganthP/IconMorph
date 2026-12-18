import { Download, ShieldCheck, Sparkles, ArrowUpRight, WandSparkles } from "lucide-react";
import { useEffect, useState } from "react";
import { DownloadSection, FaqSection, Footer } from "./components/DownloadAndFaq";
import { GitHubIcon } from "./components/Logo";
import { HeroPreview } from "./components/HeroPreview";
import { NAV_LINKS, Navbar } from "./components/Navbar";
import { FeaturesSection, HowItWorksSection, ThemesSection } from "./components/ShowcaseSections";
import { detectOs, OS_META, SITE_CONFIG } from "./config";
import {
  applyThemeToDom, readStoredChameleon, readStoredTheme, saveChameleon, saveTheme, type ThemeId,
} from "./themes";

type Asset = { name: string; browser_download_url: string };
type ReleaseInfo = { tag: string; assets: Asset[] };

export default function App() {
  const [theme, setTheme] = useState<ThemeId>(() => readStoredTheme());
  const [chameleon, setChameleon] = useState<string>(() => readStoredChameleon());
  const [activeSection, setActiveSection] = useState<string>("");
  const [showTop, setShowTop] = useState(false);
  const [release, setRelease] = useState<ReleaseInfo>({ tag: SITE_CONFIG.version, assets: [] });
  const detectedOs = detectOs();
  const osLabel = OS_META[detectedOs].label;

  useEffect(() => {
    applyThemeToDom(theme, chameleon);
  }, [theme, chameleon]);

  useEffect(() => {
    const controller = new AbortController();
    fetch("https://api.github.com/repos/LoganthP/IconMorph/releases/latest", {
      headers: { Accept: "application/vnd.github+json" },
      signal: controller.signal,
    })
      .then((response) => {
        if (!response.ok) throw new Error(`Release lookup failed: ${response.status}`);
        return response.json() as Promise<{ tag_name?: string; assets?: Asset[] }>;
      })
      .then((data) => {
        if (data.tag_name) {
          setRelease({
            tag: data.tag_name,
            assets: (data.assets ?? []).filter(a => a.browser_download_url.startsWith(SITE_CONFIG.repoUrl + "/releases/download/")),
          });
        }
      })
      .catch(() => {
        // Keep the last verified fallback version if GitHub's API is unavailable.
      });
    return () => controller.abort();
  }, []);

  const handleTheme = (t: ThemeId) => {
    setTheme(t);
    saveTheme(t);
  };

  const handleChameleon = (id: string) => {
    setChameleon(id);
    saveChameleon(id);
  };

  useEffect(() => {
    const sections = NAV_LINKS.map((l) => document.getElementById(l.id)).filter((el): el is HTMLElement => !!el);
    const navObserver = new IntersectionObserver(
      (entries) => {
        for (const e of entries) if (e.isIntersecting) setActiveSection(e.target.id);
      },
      { rootMargin: "-25% 0px -60% 0px" },
    );
    sections.forEach((s) => navObserver.observe(s));

    const reveals = Array.from(document.querySelectorAll(".reveal"));
    const revealObserver = new IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (e.isIntersecting) {
            e.target.classList.add("is-visible");
            revealObserver.unobserve(e.target);
          }
        }
      },
      { threshold: 0.1 },
    );
    reveals.forEach((el) => revealObserver.observe(el));

    const onScroll = () => setShowTop(window.scrollY > 420);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });

    return () => {
      navObserver.disconnect();
      revealObserver.disconnect();
      window.removeEventListener("scroll", onScroll);
    };
  }, []);

  return (
    <div id="top" className="min-h-screen">
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-xl focus:bg-paper focus:px-3.5 focus:py-2 focus:font-semibold focus:shadow-lg"
      >
        Skip to content
      </a>

      <Navbar theme={theme} onTheme={handleTheme} activeSection={activeSection} />

      <main id="main">
        <section className="hero-shell relative isolate overflow-hidden px-4 pb-16 pt-12 sm:px-6 sm:pb-24 sm:pt-16">
          <div className="hero-orb hero-orb-one" aria-hidden="true" />
          <div className="hero-orb hero-orb-two" aria-hidden="true" />
          <div className="hero-grain" aria-hidden="true" />
          <div className="relative mx-auto grid max-w-6xl items-center gap-12 lg:grid-cols-12 lg:gap-8">
            <div className="relative z-10 lg:col-span-6">
              <a href={SITE_CONFIG.releasesUrl} className="hero-release-pill">
                <span className="hero-live-dot" />
                <span>{release.tag} · Windows, macOS &amp; Linux</span>
                <ArrowUpRight className="size-3.5" aria-hidden="true" />
              </a>

              <p className="eyebrow mt-8">Folder &amp; shortcut designer</p>
              <h1 className="hero-title mt-4 font-display text-5xl font-semibold tracking-[-0.055em] sm:text-6xl lg:text-[68px] lg:leading-[0.99]">
                Make every
                <br />
                folder feel
                <br />
                <span className="hero-title-accent">like yours.</span>
              </h1>
              <p className="mt-6 max-w-xl text-[16px] leading-[1.8] text-ink-2 sm:text-[17px]">
                Give folders and shortcuts a face with pixel art, a favorite photo, or a frame from a GIF. Static icons stay put when you close IconMorph.
              </p>

              <div className="mt-8 flex flex-wrap items-center gap-3">
                <a href="#download" className="hero-primary-cta">
                  <Download className="size-4" aria-hidden="true" />
                  Download for {osLabel}
                  <ArrowUpRight className="size-4" aria-hidden="true" />
                </a>
                <a href={SITE_CONFIG.repoUrl} target="_blank" rel="noopener noreferrer" className="hero-secondary-cta">
                  <GitHubIcon className="size-4" aria-hidden="true" />
                  Explore on GitHub
                </a>
              </div>

              <div className="mt-8 flex flex-wrap gap-x-6 gap-y-3 text-[12px] font-medium text-ink-2">
                <span className="inline-flex items-center gap-2"><ShieldCheck className="size-4 text-success" /> Reversible changes</span>
                <span className="inline-flex items-center gap-2"><WandSparkles className="size-4 text-cham" /> Six creative modes</span>
                <span className="inline-flex items-center gap-2"><Sparkles className="size-4 text-cham" /> Open source · MIT</span>
              </div>
            </div>

            <div className="relative z-10 lg:col-span-6">
              <div className="hero-preview-frame">
                <div className="hero-preview-glow" aria-hidden="true" />
                <div className="hero-preview-caption">
                  <span className="hero-preview-dot" />
                  <span>ICONMORPH STUDIO</span>
                  <span className="ml-auto">LIVE PREVIEW</span>
                </div>
                <HeroPreview />
                <div className="hero-float-chip hero-float-chip-top">
                  <span className="hero-chip-icon">✦</span>
                  <span><b>Apply</b><small>Native desktop icon</small></span>
                </div>
                <div className="hero-float-chip hero-float-chip-bottom">
                  <span className="hero-chip-emoji">🧸</span>
                  <span><b>Time Capsule</b><small>Restore whenever you want</small></span>
                </div>
              </div>
            </div>
          </div>
          <div className="hero-bottom-note relative mx-auto mt-14 flex max-w-6xl flex-wrap items-center justify-between gap-3 border-t border-line/70 pt-5">
            <span>DESIGNED FOR THE DETAILS</span>
            <span>WINDOWS <i /> macOS <i /> LINUX</span>
            <span>NO BACKGROUND SERVICE FOR STATIC ICONS</span>
          </div>
        </section>

        <FeaturesSection />
        <HowItWorksSection />
        <ThemesSection theme={theme} onTheme={handleTheme} chameleon={chameleon} onChameleon={handleChameleon} />
        <DownloadSection detectedOs={detectedOs} version={release.tag} assets={release.assets} />
        <FaqSection />
      </main>

      <Footer showTop={showTop} />
    </div>
  );
}
