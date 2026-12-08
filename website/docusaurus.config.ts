import {themes as prismThemes} from 'prism-react-renderer';
import type {Config} from '@docusaurus/types';
import type * as Preset from '@docusaurus/preset-classic';

const repo = 'https://github.com/EttoreCSenatore/azure-landing-zone';

const config: Config = {
  title: 'Azure Landing Zone',
  tagline: 'Hub-and-spoke Azure landing zone in Terraform, deployed by GitHub Actions through OIDC.',
  favicon: 'img/favicon.svg',

  future: {
    v4: true,
  },

  url: 'https://ettorecsenatore.github.io',
  baseUrl: '/azure-landing-zone/',
  organizationName: 'EttoreCSenatore',
  projectName: 'azure-landing-zone',
  trailingSlash: false,

  onBrokenLinks: 'throw',

  markdown: {
    mermaid: true,
    hooks: {
      onBrokenMarkdownLinks: 'throw',
    },
  },
  themes: ['@docusaurus/theme-mermaid'],

  i18n: {
    defaultLocale: 'en',
    locales: ['en', 'pt-BR'],
    localeConfigs: {
      en: {label: 'English', htmlLang: 'en'},
      'pt-BR': {label: 'Português (BR)', htmlLang: 'pt-BR'},
    },
  },

  presets: [
    [
      'classic',
      {
        docs: {
          sidebarPath: './sidebars.ts',
          editUrl: `${repo}/edit/main/website/`,
          showLastUpdateTime: false,
        },
        blog: false,
        theme: {
          customCss: './src/css/custom.css',
        },
      } satisfies Preset.Options,
    ],
  ],

  themeConfig: {
    colorMode: {
      defaultMode: 'light',
      respectPrefersColorScheme: true,
    },
    mermaid: {
      theme: {light: 'neutral', dark: 'dark'},
    },
    navbar: {
      title: 'Azure Landing Zone',
      logo: {
        alt: 'Azure Landing Zone logo',
        src: 'img/logo.svg',
      },
      items: [
        {
          type: 'docSidebar',
          sidebarId: 'docsSidebar',
          position: 'left',
          label: 'Docs',
        },
        {to: '/docs/project/roadmap', label: 'Roadmap', position: 'left'},
        {type: 'localeDropdown', position: 'right'},
        {href: repo, label: 'GitHub', position: 'right'},
      ],
    },
    footer: {
      style: 'dark',
      links: [
        {
          title: 'Start',
          items: [
            {label: 'Introduction', to: '/docs/intro'},
            {label: 'Quick start', to: '/docs/quick-start'},
            {label: 'Architecture', to: '/docs/architecture'},
          ],
        },
        {
          title: 'Reference',
          items: [
            {label: 'Modules', to: '/docs/modules'},
            {label: 'CI/CD with OIDC', to: '/docs/ci-cd-oidc'},
            {label: 'Remote state', to: '/docs/remote-state'},
            {label: 'Security', to: '/docs/security'},
          ],
        },
        {
          title: 'Project',
          items: [
            {label: 'Roadmap', to: '/docs/project/roadmap'},
            {label: 'Decisions', to: '/docs/project/decisions'},
            {label: 'Source code', href: repo},
          ],
        },
      ],
      copyright: `Azure Landing Zone © ${new Date().getFullYear()} Ettore Senatore. Code under Apache-2.0, docs under CC BY-SA 4.0. Built with Docusaurus.`,
    },
    prism: {
      theme: prismThemes.github,
      darkTheme: prismThemes.dracula,
      additionalLanguages: ['hcl', 'bash', 'yaml', 'json'],
    },
  } satisfies Preset.ThemeConfig,
};

export default config;
