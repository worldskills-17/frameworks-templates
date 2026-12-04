export default function Home() {
  return (
    <div style={{ padding: '2rem', fontFamily: 'system-ui, sans-serif' }}>
      <h1 style={{ color: '#000', fontSize: '2rem', fontWeight: 'bold' }}>
        Next.js - It works!
      </h1>
      <p style={{ marginTop: '1rem', color: '#666' }}>
        Your Next.js application is running successfully. Database status:{' '}
        <a href="/db-status/" style={{ textDecoration: 'underline' }}>/db-status/</a>
      </p>
    </div>
  );
}
