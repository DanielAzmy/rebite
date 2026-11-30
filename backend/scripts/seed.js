const bcrypt = require('bcryptjs');
const { tables, id, values, save } = require('../src/store');
if (process.env.NODE_ENV === 'production') throw new Error('Demo seed is disabled in production');
const password = 'RebiteLocal!2026';
for (const role of ['admin', 'provider', 'customer', 'charity']) {
  const email = `${role}@rebite.local`;
  if (!values('users').some(u => u.email === email)) {
    const user = { id: id('usr'), email, full_name: `Local ${role}`, phone: `+20100000000${['admin','provider','customer','charity'].indexOf(role)}`, password_hash: bcrypt.hashSync(password, 12), role, status: 'active', city_id: 'cairo', profile: {}, created_at: new Date().toISOString() };
    tables.users.set(user.id, user);
  }
}
const provider = values('users').find(u => u.email === 'provider@rebite.local');
if (!values('offers').some(o => o.provider_id === provider.id && o.expires_at > Date.now())) {
  for (const type of ['donation', 'discounted']) {
    const offer = { id: id('off'), provider_id: provider.id, title: type === 'donation' ? 'Fresh vegetable meals' : 'Bakery surprise bag', description: 'Local demo offer', type, total_portions: 20, available_portions: 20, unit_price_minor: type === 'donation' ? 0 : 5000, currency: 'EGP', category_id: 'meals', city_id: 'cairo', prepared_at: new Date().toISOString(), expires_at: Date.now() + 7 * 86400000, pickup_address: 'Demo kitchen, Cairo', fulfillment: ['pickup'], status: 'published' };
    tables.offers.set(offer.id, offer);
  }
}
save();
console.log('Demo users: admin@rebite.local, provider@rebite.local, customer@rebite.local, charity@rebite.local');
console.log(`Demo password: ${password}`);
