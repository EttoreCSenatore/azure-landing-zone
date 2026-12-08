import type {ReactNode} from 'react';
import Link from '@docusaurus/Link';
import Translate, {translate} from '@docusaurus/Translate';
import Layout from '@theme/Layout';
import Heading from '@theme/Heading';

import styles from './index.module.css';

type Feature = {title: string; body: string};

const features: Feature[] = [
  {
    title: translate({id: 'home.feature.0.title', message: 'Hub-and-spoke networking'}),
    body: translate({id: 'home.feature.0.body', message: 'A hub VNet for shared services and Private Link, spokes per workload, peered both ways from one module call.'}),
  },
  {
    title: translate({id: 'home.feature.1.title', message: 'Deny-by-default NSGs'}),
    body: translate({id: 'home.feature.1.body', message: 'Every subnet gets its own NSG with explicit deny rules, no implicit internet egress, and logs in Log Analytics.'}),
  },
  {
    title: translate({id: 'home.feature.2.title', message: 'Private endpoint'}),
    body: translate({id: 'home.feature.2.body', message: 'A storage account with public access disabled, reachable only through a private endpoint and hub-hosted private DNS.'}),
  },
  {
    title: translate({id: 'home.feature.3.title', message: 'Remote state in Azure Storage'}),
    body: translate({id: 'home.feature.3.body', message: 'Entra ID only (account keys disabled), versioning, soft delete, geo-zone redundancy and a delete lock.'}),
  },
  {
    title: translate({id: 'home.feature.4.title', message: 'GitHub OIDC, no secrets'}),
    body: translate({id: 'home.feature.4.body', message: 'Pull requests plan with a read-only identity; only the protected environment can apply. No client secret exists.'}),
  },
  {
    title: translate({id: 'home.feature.5.title', message: 'Checked on every push'}),
    body: translate({id: 'home.feature.5.body', message: 'terraform fmt, validate and test, TFLint and Checkov run in CI and locally through Docker.'}),
  },
];

const tags = ['Terraform', 'Azure', 'GitHub Actions', 'OIDC', 'Checkov'];

export default function Home(): ReactNode {
  return (
    <Layout
      title={translate({id: 'home.title', message: 'Azure landing zone in Terraform'})}
      description={translate({
        id: 'home.description',
        message: 'Hub-and-spoke Azure landing zone in Terraform with NSGs, a private endpoint, remote state in Azure Storage and GitHub OIDC CI.',
      })}>
      <header className={styles.hero}>
        <div className="container">
          <Heading as="h1" className={styles.title}>
            Azure Landing Zone
          </Heading>
          <p className={styles.tagline}>
            <Translate id="home.tagline">
              A small, secure-by-default Azure foundation in Terraform: hub-and-spoke networks, NSGs, Private Link and remote state, deployed by GitHub Actions without a single stored secret.
            </Translate>
          </p>
          <div className={styles.roles}>
            {tags.map((t) => (
              <span key={t} className={styles.role}>
                {t}
              </span>
            ))}
          </div>
          <div className={styles.buttons}>
            <Link className="button button--primary button--lg" to="/docs/intro">
              <Translate id="home.docs">Read the docs</Translate>
            </Link>
            <Link className="button button--secondary button--lg" to="/docs/quick-start">
              <Translate id="home.quickstart">Quick start</Translate>
            </Link>
          </div>
        </div>
      </header>
      <main className="container">
        <section className={styles.features}>
          {features.map((f) => (
            <div key={f.title} className={styles.card}>
              <Heading as="h3">{f.title}</Heading>
              <p>{f.body}</p>
            </div>
          ))}
        </section>
      </main>
    </Layout>
  );
}
