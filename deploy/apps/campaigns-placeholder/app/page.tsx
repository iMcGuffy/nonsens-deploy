export default function Page() {
  return (
    <main className="shell">
      <section className="panel" aria-label="Campaigns placeholder">
        <p className="eyebrow">campaigns.nonsens.io</p>
        <h1>NONSENS Campaigns</h1>
        <p className="lede">
          This placeholder confirms that routing, Nginx, DNS, and PM2 are ready
          for the future campaigns application.
        </p>
        <div className="status">
          <span className="dot" />
          <span>Deployment placeholder active on port 3019</span>
        </div>
      </section>
    </main>
  );
}

