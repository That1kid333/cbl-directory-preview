// CBL Directory — Supabase Client
// Shared across all directory pages

// CBL-Rides Supabase (shared with app.citybucketlist.com)
const SUPABASE_URL = 'https://jgbaqzgkdqqvxmqytgsx.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImpnYmFxemdrZHFxdnhtcXl0Z3N4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzExODg5NzksImV4cCI6MjA0Njc2NDk3OX0.XpmQLQy2Mm2vgWg6UourHAapIee3JfuS1Ncz5mt8610';

// Lightweight fetch wrapper — no npm needed for static HTML
const db = {
  async get(table, params = {}) {
    const url = new URL(`${SUPABASE_URL}/rest/v1/${table}`);
    Object.entries(params).forEach(([k, v]) => url.searchParams.set(k, v));
    const res = await fetch(url, {
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${SUPABASE_ANON_KEY}`,
        'Content-Type': 'application/json',
      }
    });
    if (!res.ok) throw new Error(await res.text());
    return res.json();
  },

  async post(table, body, token = null) {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/${table}`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${token || SUPABASE_ANON_KEY}`,
        'Content-Type': 'application/json',
        Prefer: 'return=representation',
      },
      body: JSON.stringify(body),
    });
    if (!res.ok) throw new Error(await res.text());
    return res.json();
  },

  async rpc(fn, args = {}, token = null) {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${fn}`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_ANON_KEY,
        Authorization: `Bearer ${token || SUPABASE_ANON_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(args),
    });
    if (!res.ok) throw new Error(await res.text());
    return res.json();
  }
};

// Auth helpers
const auth = {
  async signIn(email, password) {
    const res = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_ANON_KEY,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ email, password }),
    });
    const data = await res.json();
    if (data.access_token) {
      localStorage.setItem('cbl_dir_token', data.access_token);
      localStorage.setItem('cbl_dir_user', JSON.stringify(data.user));
    }
    return data;
  },

  async signUp(email, password) {
    const res = await fetch(`${SUPABASE_URL}/auth/v1/signup`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_ANON_KEY,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ email, password }),
    });
    return res.json();
  },

  signOut() {
    localStorage.removeItem('cbl_dir_token');
    localStorage.removeItem('cbl_dir_user');
    window.location.reload();
  },

  getToken() {
    return localStorage.getItem('cbl_dir_token');
  },

  getUser() {
    try {
      return JSON.parse(localStorage.getItem('cbl_dir_user'));
    } catch {
      return null;
    }
  },

  isLoggedIn() {
    return !!this.getToken();
  }
};

// Render helpers
const render = {
  businessCard(b) {
    const img = b.logo_url
      ? `<img src="${b.logo_url}" alt="${b.business_name}">`
      : `<div style="width:100%;height:100%;background:linear-gradient(135deg,#1a1a1a,#2a2a2a);display:flex;align-items:center;justify-content:center;font-size:32px;">🏢</div>`;

    const badge = b.verified_by_admin
      ? `<div class="biz-badge">CBL PARTNER</div>`
      : b.directory_category === 'eats' ? `<div class="biz-badge">FEATURED</div>` : '';

    const rating = b.rating
      ? `<div class="biz-rating">★ ${Number(b.rating).toFixed(1)}</div>` : '';

    const catLabel = {
      eats: 'Restaurants',
      hotel: 'Hotels',
      auto_store: 'Auto',
      gas_station: 'Gas & Fuel',
      retail: 'Shopping',
    }[b.business_type] || b.business_type || 'Business';

    return `
      <div class="biz-card">
        <a href="profile.html?id=${b.id}">
          <div class="biz-img">${img}${badge}${rating}</div>
          <div class="biz-body">
            <h3>${b.business_name}</h3>
            <div class="biz-cat">${catLabel}${b.directory_category ? ' • ' + b.directory_category : ''}</div>
            <div class="biz-desc">${b.description || b.about_text || 'Local business on CBL Directory'}</div>
            <div class="biz-meta">
              <span>${b.city || 'Atlanta'}</span>
              <span>${b.hours_of_operation ? 'Open' : ''}</span>
            </div>
          </div>
        </a>
      </div>`;
  },

  listingCard(l) {
    const img = l.photos && l.photos.length > 0
      ? `<img src="${l.photos[0]}" alt="${l.title}">`
      : `<div style="width:100%;height:100%;background:#1a1a1a;display:flex;align-items:center;justify-content:center;font-size:40px;">${render.categoryEmoji(l.category)}</div>`;

    const badge = l.featured ? `<div class="biz-badge">FEATURED</div>` : '';
    const urgentBadge = l.urgent ? `<div class="biz-badge" style="background:#FF4444;">URGENT</div>` : '';
    const price = l.price
      ? `<div class="biz-rating" style="background:rgba(0,0,0,.7);color:var(--gold);">$${Number(l.price).toLocaleString()}</div>`
      : l.price_type === 'free' ? `<div class="biz-rating" style="background:#22C55E;color:#fff;">FREE</div>` : '';

    return `
      <div class="biz-card">
        <a href="listing.html?id=${l.id}">
          <div class="biz-img">${img}${badge}${urgentBadge}${price}</div>
          <div class="biz-body">
            <h3>${l.title}</h3>
            <div class="biz-cat">${l.category}</div>
            <div class="biz-desc">${l.description || ''}</div>
            <div class="biz-meta">
              <span>${l.neighborhood || l.city || 'Atlanta'}</span>
              <span>${render.timeAgo(l.created_at)}</span>
            </div>
          </div>
        </a>
      </div>`;
  },

  categoryEmoji(cat) {
    const map = { vehicles: '🚗', electronics: '📱', furniture: '🛋️', services: '🔧', jobs: '💼', housing: '🏠', tickets: '🎟️', free: '🎁', general: '📦' };
    return map[cat] || '📦';
  },

  timeAgo(dateStr) {
    const diff = Date.now() - new Date(dateStr).getTime();
    const h = Math.floor(diff / 3600000);
    if (h < 1) return 'just now';
    if (h < 24) return `${h}h ago`;
    const d = Math.floor(h / 24);
    return d === 1 ? 'yesterday' : `${d}d ago`;
  },

  skeleton(n = 3) {
    return Array(n).fill(`
      <div class="biz-card" style="pointer-events:none">
        <div class="biz-img" style="background:linear-gradient(90deg,#1a1a1a 25%,#222 50%,#1a1a1a 75%);background-size:200% 100%;animation:shimmer 1.5s infinite;"></div>
        <div class="biz-body">
          <div style="height:16px;background:#222;border-radius:4px;margin-bottom:8px;animation:shimmer 1.5s infinite;"></div>
          <div style="height:12px;background:#1a1a1a;border-radius:4px;width:60%;animation:shimmer 1.5s infinite;"></div>
        </div>
      </div>`).join('');
  }
};

// Inject shimmer keyframes once
if (!document.getElementById('cbl-shimmer')) {
  const s = document.createElement('style');
  s.id = 'cbl-shimmer';
  s.textContent = `@keyframes shimmer{0%{background-position:200% 0}100%{background-position:-200% 0}}`;
  document.head.appendChild(s);
}
