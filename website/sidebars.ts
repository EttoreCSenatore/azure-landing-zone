import type {SidebarsConfig} from '@docusaurus/plugin-content-docs';

const sidebars: SidebarsConfig = {
  docsSidebar: [
    'intro',
    'quick-start',
    'architecture',
    {
      type: 'category',
      label: 'Reference',
      collapsed: false,
      items: ['modules', 'ci-cd-oidc', 'remote-state', 'security'],
    },
    {
      type: 'category',
      label: 'Operations',
      collapsed: false,
      items: ['operations/add-a-spoke', 'operations/local-checks', 'operations/cost-and-teardown'],
    },
    {
      type: 'category',
      label: 'Project',
      collapsed: false,
      items: ['project/roadmap', 'project/decisions', 'project/license'],
    },
  ],
};

export default sidebars;
