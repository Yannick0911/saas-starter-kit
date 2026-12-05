# SaaS Starter Kit v2 — Hardened AI-Native Engineering Foundation

![Security](https://img.shields.io/badge/OWASP-Top_10:2025-000000?style=flat-square&logo=owasp&logoColor=white)
![Next.js](https://img.shields.io/badge/Template-Next.js_16_+_Tailwind_v4-000000?style=flat-square&logo=nextdotjs&logoColor=white)
![Playwright](https://img.shields.io/badge/Automation-Playwright_Extractor-2EAD33?style=flat-square&logo=playwright&logoColor=white)
![Gitleaks](https://img.shields.io/badge/Pre--Commit-Gitleaks-2ea44f?style=flat-square)

**SaaS Starter Kit v2** is my personal, battle-tested **production foundation and AI-agent governance harness** used to bootstrap every SaaS application and flagship web experience I build.

Hardened after a cross-audit against **OWASP Top 10:2025**, **OWASP API Security Top 10**, **2025–2026 AI-assisted coding risks** (slopsquatting, prompt injection, Supabase RLS leaks), and **GDPR / ARTCI (Côte d'Ivoire)** data privacy requirements.

---

## Architecture

```mermaid
flowchart TD
    RULES[".agents/rules/<br/>Hardened Engineering & Security Rules"] --> INIT["Scaffolding Scripts<br/>(new-premium-project.sh · init-poc-v2.sh)"]
    EXT["Playwright Headless Extractor<br/>(Computed CSS · Fonts · Tokens)"] --> INIT
    INIT --> APP["Production Next.js 16 / SaaS App<br/>(TDD · Gitleaks · Strict TS · Zero-Slop UI)"]
    PIPE["Two-Phase Automated Build Pipeline<br/>(n8n-build.sh · Validation Gates)"] --> APP
```

---

## What's Inside

- **Hardened Rule Corpus (`.agents/rules/`)**:
  - `00-code-quality-core.md` — Strict TDD, native-first architecture, `PROJECT_STATUS.md` portable memory.
  - `05-ai-agent-safety.md` — Defenses against slopsquatting, malicious shell execution, and untrusted repos.
  - `10-security-checklist.md` — OWASP Top 10 + West African Mobile Money (Wave, Orange Money, MTN MoMo, Djamo) webhook hardening.
  - `15-privacy-legal-checklist.md` — GDPR & Côte d'Ivoire ARTCI compliance.
  - `20-launch-checklist.md` — Core Web Vitals, WCAG accessibility, SEO, cache headers.
  - `25-project-conventions.md` — Shared port registry, retroactive `.gitignore` safety, zero-emoji UI rule.
  - `30-web-design-workflow.md` & `35-premium-feel-checklist.md` — Anti-slop design engineering, 60-30-10 color balance, typography, and motion craft.
- **Custom Engineering Tooling (`tools/`)**:
  - Automated Next.js 16 + Tailwind v4 + local `.woff2` scaffolding scripts.
  - Playwright Headless Design System Extractor (`extract-design-system/`).
  - Two-phase automated build & QA pipeline (`n8n-build.sh`).

---

## Development Timeline & Metrics

| Metric | Value |
|---|---|
| **Development Window** | Sep 2026 – Dec 2026 |
| **Active Build Days** | 11 focused engineering days |
| **Commit History** | 83 structured commits |
| **Role** | Creator & Maintainer |

---

## Author

Built by **Yannick Sica** — Full-Stack Engineer & AI-Native Solo Builder (Abidjan, Côte d'Ivoire).
