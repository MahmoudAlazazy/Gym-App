// Screenshots the built console. With --stub the API answers from fixtures so
// the layout and the empty/blocked states can be inspected before an admin
// login exists. Fixtures are for layout only; they are never part of the app.
import { existsSync, readFileSync } from 'node:fs';
import { chromium } from 'playwright';

const args = process.argv.slice(2);
const flag = (name, fallback) => {
  const hit = args.find((a) => a.startsWith(`--${name}=`));
  return hit ? hit.slice(name.length + 3) : fallback;
};

const base = flag('base', 'http://localhost:4173');
const out = flag('out', '/tmp/shot.png');
const route = flag('route', '/signin');
const mode = flag('mode', 'full');
const width = Number(flag('width', '1440'));
const height = Number(flag('height', '1000'));
const fullPage = args.includes('--full');
// --locale=ar photographs the console in Arabic; the default is English, which
// is what a fresh load opens in.
const locale = flag('locale', 'en');

const adminId = '99999999-9999-9999-9999-999999999901';
const coachIds = [
  '11111111-1111-1111-1111-111111111101', '11111111-1111-1111-1111-111111111102',
  '11111111-1111-1111-1111-111111111103', '11111111-1111-1111-1111-111111111104',
  '11111111-1111-1111-1111-111111111105', '11111111-1111-1111-1111-111111111106',
];
const clientIds = [
  '22222222-2222-2222-2222-222222222201', '22222222-2222-2222-2222-222222222202',
  '22222222-2222-2222-2222-222222222203', '22222222-2222-2222-2222-222222222204',
  '22222222-2222-2222-2222-222222222205', '22222222-2222-2222-2222-222222222206',
  '22222222-2222-2222-2222-222222222207', '22222222-2222-2222-2222-222222222208',
];

// The notifications table the console reads and writes. Rows are what the app
// reads; the console groups them by batch_id into one line per send.
const announcementRows = [
  { id: 'n-1', user_id: coachIds[0], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: '2026-12-13T19:00:00Z', created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-2', user_id: coachIds[1], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: '2026-12-13T20:10:00Z', created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-3', user_id: coachIds[2], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: null, created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-4', user_id: clientIds[0], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: '2026-12-13T21:40:00Z', created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-5', user_id: clientIds[1], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: null, created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-6', user_id: clientIds[2], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: null, created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-7', user_id: clientIds[3], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: null, created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-8', user_id: clientIds[4], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: null, created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-9', user_id: clientIds[5], body: 'الجيم مقفول بكرة للصيانة، والتمرين بيبدأ تاني يوم الخميس الساعة 6 الصبح.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000001', read_at: null, created_at: '2026-12-13T18:05:00Z' },
  { id: 'n-10', user_id: coachIds[0], body: 'Ahmed, your plan now has a fourth training day. Open the app and check the new week.', batch_id: 'aaaaaaaa-0000-0000-0000-000000000002', read_at: '2026-12-11T10:20:00Z', created_at: '2026-12-11T09:40:00Z' },
];

// The console filters on kind, so every fixture row carries the one kind an
// announcement has.
for (const row of announcementRows) row.kind = 'announcement';

const full = {
  people: [
    { id: adminId, full_name: 'محمود محمد', email: 'admin@example.com', phone: null, role: 'admin', status: 'active', created_at: '2026-11-20T10:00:00Z', coach_listed: null, active_subscriptions: 0 },
    { id: coachIds[0], full_name: 'أحمد خالد', email: 'ahmed@example.com', phone: '+201000000010', role: 'coach', status: 'active', created_at: '2026-12-13T21:00:00Z', coach_listed: true, active_subscriptions: 0 },
    { id: coachIds[1], full_name: 'عمر حسن', email: 'omar@example.com', phone: null, role: 'coach', status: 'active', created_at: '2026-12-10T21:00:00Z', coach_listed: false, active_subscriptions: 0 },
    { id: coachIds[2], full_name: 'سارة نبيل', email: 'sara@example.com', phone: null, role: 'coach', status: 'suspended', created_at: '2026-11-28T21:00:00Z', coach_listed: false, active_subscriptions: 0 },
    { id: clientIds[0], full_name: 'منى فؤاد', email: 'yara@example.com', phone: null, role: 'client', status: 'active', created_at: '2026-12-13T22:10:00Z', coach_listed: null, active_subscriptions: 1 },
    { id: clientIds[1], full_name: 'نور عادل', email: 'nour.adel@example.com', phone: null, role: 'client', status: 'active', created_at: '2026-12-09T18:30:00Z', coach_listed: null, active_subscriptions: 1 },
    { id: clientIds[2], full_name: 'حسن علي', email: 'hassan@example.com', phone: null, role: 'client', status: 'active', created_at: '2026-11-26T09:15:00Z', coach_listed: null, active_subscriptions: 0 },
    { id: clientIds[3], full_name: 'دينا محمود', email: 'dina@example.com', phone: null, role: 'client', status: 'active', created_at: '2026-11-03T09:15:00Z', coach_listed: null, active_subscriptions: 1 },
    { id: clientIds[4], full_name: 'طارق سمير', email: 'tarek@example.com', phone: null, role: 'client', status: 'suspended', created_at: '2026-10-17T09:15:00Z', coach_listed: null, active_subscriptions: 0 },
    { id: clientIds[5], full_name: null, email: 'salma@example.com', phone: null, role: 'client', status: 'active', created_at: '2026-09-28T09:15:00Z', coach_listed: null, active_subscriptions: 0 },
  ],
  profiles: [
    { id: adminId, role: 'admin', full_name: 'محمود محمد', phone: null, avatar_url: null, created_at: '2026-11-20T10:00:00Z', updated_at: '2026-11-20T10:00:00Z' },
    { id: coachIds[0], role: 'coach', full_name: 'أحمد خالد', phone: null, avatar_url: null, created_at: '2026-12-13T21:00:00Z', updated_at: '2026-12-13T21:00:00Z' },
    { id: coachIds[1], role: 'coach', full_name: 'عمر حسن', phone: null, avatar_url: null, created_at: '2026-12-10T21:00:00Z', updated_at: '2026-12-10T21:00:00Z' },
    { id: coachIds[2], role: 'coach', full_name: 'سارة نبيل', phone: null, avatar_url: null, created_at: '2026-11-28T21:00:00Z', updated_at: '2026-11-28T21:00:00Z' },
    { id: coachIds[3], role: 'coach', full_name: 'يوسف إبراهيم', phone: null, avatar_url: null, created_at: '2026-10-02T09:00:00Z', updated_at: '2026-10-02T09:00:00Z' },
    { id: coachIds[4], role: 'coach', full_name: 'هالة سامي', phone: null, avatar_url: null, created_at: '2026-09-14T09:00:00Z', updated_at: '2026-09-14T09:00:00Z' },
    { id: coachIds[5], role: 'coach', full_name: 'كريم فتحي', phone: null, avatar_url: null, created_at: '2026-08-20T09:00:00Z', updated_at: '2026-08-20T09:00:00Z' },
    { id: clientIds[0], role: 'client', full_name: 'منى فؤاد', phone: null, avatar_url: null, created_at: '2026-12-13T22:10:00Z', updated_at: '2026-12-13T22:10:00Z' },
    { id: clientIds[1], role: 'client', full_name: 'نور عادل', phone: null, avatar_url: null, created_at: '2026-12-09T18:30:00Z', updated_at: '2026-12-09T18:30:00Z' },
    { id: clientIds[2], role: 'client', full_name: 'حسن علي', phone: null, avatar_url: null, created_at: '2026-11-26T09:15:00Z', updated_at: '2026-11-26T09:15:00Z' },
    { id: clientIds[3], role: 'client', full_name: 'دينا محمود', phone: null, avatar_url: null, created_at: '2026-11-03T09:15:00Z', updated_at: '2026-11-03T09:15:00Z' },
    { id: clientIds[4], role: 'client', full_name: 'طارق سمير', phone: null, avatar_url: null, created_at: '2026-10-17T09:15:00Z', updated_at: '2026-10-17T09:15:00Z' },
    { id: clientIds[5], role: 'client', full_name: 'سلمى حسني', phone: null, avatar_url: null, created_at: '2026-09-28T09:15:00Z', updated_at: '2026-09-28T09:15:00Z' },
    { id: clientIds[6], role: 'client', full_name: 'عمرو جمال', phone: null, avatar_url: null, created_at: '2026-09-09T09:15:00Z', updated_at: '2026-09-09T09:15:00Z' },
    { id: clientIds[7], role: 'client', full_name: 'رنا فؤاد', phone: null, avatar_url: null, created_at: '2026-08-15T09:15:00Z', updated_at: '2026-08-15T09:15:00Z' },
  ],
  coaches: [
    { id: coachIds[0], display_name: 'أحمد خالد', headline: 'Strength and hypertrophy coach', bio: null, specialty: 'Strength', city: 'Cairo', years_experience: 10, rating: 4.9, reviews_count: 128, clients_count: 1, is_listed: true, specialities: ['Strength'], applied_at: '2026-12-12T09:00:00Z' },
    { id: coachIds[1], display_name: 'عمر حسن', headline: 'Fat loss and conditioning', bio: null, specialty: 'Fat loss', city: 'Alexandria', years_experience: 7, rating: 4.8, reviews_count: 91, clients_count: 2, is_listed: false, specialities: ['Fat loss'], applied_at: '2026-12-09T09:00:00Z' },
    { id: coachIds[2], display_name: 'سارة نبيل', headline: 'Mobility and postpartum training', bio: null, specialty: 'Mobility', city: 'Giza', years_experience: 6, rating: 5.0, reviews_count: 47, clients_count: 1, is_listed: true, specialities: ['Mobility'], applied_at: '2026-11-27T09:00:00Z' },
    { id: coachIds[3], display_name: 'يوسف إبراهيم', headline: 'Powerlifting and meet prep', bio: null, specialty: 'Powerlifting', city: 'Cairo', years_experience: 9, rating: 4.7, reviews_count: 63, clients_count: 1, is_listed: true, specialities: ['Powerlifting'], applied_at: '2026-10-02T09:00:00Z' },
    { id: coachIds[4], display_name: 'هالة سامي', headline: 'Nutrition and habit coaching', bio: null, specialty: 'Nutrition', city: 'Mansoura', years_experience: 5, rating: 4.6, reviews_count: 38, clients_count: 1, is_listed: true, specialities: ['Nutrition'], applied_at: '2026-09-14T09:00:00Z' },
    { id: coachIds[5], display_name: 'كريم فتحي', headline: 'Beginner-friendly strength', bio: null, specialty: 'Strength', city: 'Aswan', years_experience: 4, rating: 4.5, reviews_count: 21, clients_count: 1, is_listed: true, specialities: ['Strength'], applied_at: '2026-08-20T09:00:00Z' },
  ],
  plans: [
    { id: 'plan-pro', coach_id: coachIds[0], name: 'Pro', price_cents: 150000, currency: 'EGP', interval_months: 1, is_active: true },
    { id: 'plan-basic', coach_id: coachIds[1], name: 'Starter', price_cents: 60000, currency: 'EGP', interval_months: 1, is_active: true },
  ],
  subscriptions: [
    { id: 'sub-1', client_id: clientIds[0], coach_id: coachIds[0], plan_id: 'plan-pro', status: 'active', started_at: '2026-12-01T10:00:00Z', current_period_end: '2027-01-01T10:00:00Z', created_at: '2026-12-01T10:00:00Z' },
    { id: 'sub-2', client_id: clientIds[1], coach_id: coachIds[1], plan_id: 'plan-basic', status: 'active', started_at: '2026-12-05T10:00:00Z', current_period_end: '2027-01-05T10:00:00Z', created_at: '2026-12-05T10:00:00Z' },
    { id: 'sub-3', client_id: clientIds[2], coach_id: coachIds[1], plan_id: 'plan-basic', status: 'canceled', started_at: '2026-11-02T10:00:00Z', current_period_end: '2026-12-02T10:00:00Z', created_at: '2026-11-02T10:00:00Z' },
    { id: 'sub-4', client_id: clientIds[1], coach_id: coachIds[0], plan_id: 'plan-pro', status: 'pending', started_at: null, current_period_end: null, receipt_path: '22222222-2222-2222-2222-222222222202/demo-receipt-1.png', receipt_uploaded_at: '2026-12-14T01:20:00Z', reviewed_at: null, reviewed_by: null, review_note: null, created_at: '2026-12-14T01:18:00Z' },
    { id: 'sub-5', client_id: clientIds[2], coach_id: coachIds[1], plan_id: 'plan-basic', status: 'pending', started_at: null, current_period_end: null, receipt_path: '22222222-2222-2222-2222-222222222203/demo-receipt-2.png', receipt_uploaded_at: '2026-12-13T22:05:00Z', reviewed_at: null, reviewed_by: null, review_note: null, created_at: '2026-12-13T22:00:00Z' },
    { id: 'sub-6', client_id: clientIds[3], coach_id: coachIds[0], plan_id: 'plan-pro', status: 'active', started_at: '2026-12-12T09:10:00Z', current_period_end: '2027-01-12T09:10:00Z', receipt_path: '22222222-2222-2222-2222-222222222204/demo-receipt-1.png', receipt_uploaded_at: '2026-12-12T09:04:00Z', reviewed_at: '2026-12-12T09:10:00Z', reviewed_by: adminId, review_note: 'Transfer matches the Pro plan for December.', created_at: '2026-12-12T09:02:00Z' },
    { id: 'sub-8', client_id: clientIds[5], coach_id: coachIds[0], plan_id: 'plan-pro', status: 'pending', started_at: null, current_period_end: null, receipt_path: '22222222-2222-2222-2222-222222222206/no-file.png', receipt_uploaded_at: '2026-12-13T12:10:00Z', reviewed_at: null, reviewed_by: null, review_note: null, created_at: '2026-12-13T12:08:00Z' },
    { id: 'sub-9', client_id: clientIds[6], coach_id: coachIds[1], plan_id: 'plan-basic', status: 'pending', started_at: null, current_period_end: null, receipt_path: '22222222-2222-2222-2222-222222222207/broken.png', receipt_uploaded_at: '2026-12-12T18:40:00Z', reviewed_at: null, reviewed_by: null, review_note: null, created_at: '2026-12-12T18:38:00Z' },
    { id: 'sub-7', client_id: clientIds[4], coach_id: coachIds[1], plan_id: 'plan-basic', status: 'rejected', started_at: null, current_period_end: null, receipt_path: '22222222-2222-2222-2222-222222222205/demo-receipt-4.png', receipt_uploaded_at: '2026-12-11T16:31:00Z', reviewed_at: '2026-12-11T16:40:00Z', reviewed_by: adminId, review_note: 'The picture shows 600 EGP for a Pro plan, so it does not cover the tier.', created_at: '2026-12-11T16:30:00Z' },
  ],
  // Thirty payments, the same count the monthly and coach tables report, so the
  // list footer and its pager agree with the numbers above them. The eight
  // December rows add up to EGP 5,700, the figure the monthly table shows.
  payments: (() => {
    const december = [
      ['pay-4', 'sub-1', 'ORD-88401', 150000, 'failed', '2026-12-11T08:15:00Z'],
      ['pay-3', 'sub-3', 'ORD-87990', 60000, 'refunded', '2026-12-08T10:05:00Z'],
      ['pay-2', 'sub-2', 'ORD-88240', 60000, 'paid', '2026-12-05T10:04:00Z'],
      ['pay-1', 'sub-1', 'ORD-88213', 150000, 'paid', '2026-12-01T10:02:00Z'],
      ['pay-5', 'sub-4', 'ORD-88410', 60000, 'paid', '2026-12-09T13:40:00Z'],
      ['pay-6', 'sub-5', 'ORD-88417', 60000, 'paid', '2026-12-12T10:00:00Z'],
      ['pay-7', 'sub-6', 'ORD-88422', 15000, 'paid', '2026-12-03T09:10:00Z'],
      ['pay-8', 'sub-2', 'ORD-88425', 15000, 'paid', '2026-12-06T11:20:00Z'],
    ];
    const older = [
      ...Array.from({ length: 10 }, (_, i) => [
        `pay-n${i + 1}`, i % 2 ? 'sub-1' : 'sub-2', `ORD-87${String(100 + i)}`, i % 3 === 0 ? 150000 : 60000, 'paid',
        `2026-11-${String(2 + i * 3).padStart(2, '0')}T09:30:00Z`,
      ]),
      ...Array.from({ length: 6 }, (_, i) => [
        `pay-o${i + 1}`, i % 2 ? 'sub-3' : 'sub-4', `ORD-86${String(200 + i)}`, i % 2 ? 150000 : 60000, 'paid',
        `2026-10-${String(4 + i * 5).padStart(2, '0')}T09:30:00Z`,
      ]),
      ...Array.from({ length: 3 }, (_, i) => [
        `pay-s${i + 1}`, 'sub-5', `ORD-85${String(300 + i)}`, 60000, 'paid', `2026-09-${String(6 + i * 9).padStart(2, '0')}T09:30:00Z`,
      ]),
      ['pay-a1', 'sub-6', 'ORD-84-001', 60000, 'paid', '2026-08-11T09:30:00Z'],
      ['pay-j1', 'sub-1', 'ORD-84-002', 60000, 'paid', '2026-07-14T09:30:00Z'],
      ['pay-j2', 'sub-2', 'ORD-84-003', 60000, 'paid', '2026-07-28T09:30:00Z'],
    ];
    const rows = [...december, ...older].map(([id, subscription_id, paymob_order_id, amount_cents, status, created_at]) => ({
      id,
      subscription_id,
      paymob_order_id,
      amount_cents,
      currency: 'EGP',
      status,
      created_at,
    }));
    return rows.sort((a, b) => (a.created_at < b.created_at ? 1 : -1));
  })(),
  platform_revenue_monthly: [
    { month: '2026-12-01', currency: 'EGP', gross_cents: 570000, payment_count: 8 },
    { month: '2026-11-01', currency: 'EGP', gross_cents: 870000, payment_count: 10 },
    { month: '2026-10-01', currency: 'EGP', gross_cents: 540000, payment_count: 6 },
    { month: '2026-09-01', currency: 'EGP', gross_cents: 270000, payment_count: 3 },
    { month: '2026-08-01', currency: 'EGP', gross_cents: 60000, payment_count: 1 },
    { month: '2026-07-01', currency: 'EGP', gross_cents: 120000, payment_count: 2 },
  ],
  coach_earnings: [
    { coach_id: coachIds[0], currency: 'EGP', gross_cents: 450000, payment_count: 3, last_payment_at: '2026-12-01T10:02:00Z' },
    { coach_id: coachIds[1], currency: 'EGP', gross_cents: 180000, payment_count: 3, last_payment_at: '2026-12-05T10:04:00Z' },
    { coach_id: coachIds[2], currency: 'EGP', gross_cents: 540000, payment_count: 9, last_payment_at: '2026-12-08T10:04:00Z' },
    { coach_id: coachIds[3], currency: 'EGP', gross_cents: 600000, payment_count: 4, last_payment_at: '2026-12-10T10:04:00Z' },
    { coach_id: coachIds[4], currency: 'EGP', gross_cents: 60000, payment_count: 1, last_payment_at: '2026-11-22T10:04:00Z' },
    { coach_id: coachIds[5], currency: 'EGP', gross_cents: 600000, payment_count: 10, last_payment_at: '2026-12-11T10:04:00Z' },
  ],
  notifications: announcementRows,
  coach_applications: [
    { id: 'app-1', user_id: clientIds[2], full_name: 'يوسف إبراهيم', email: 'youssef@example.com', phone: '+201000000001', country: 'Egypt', date_of_birth: '1996-04-11', specialities: ['Powerlifting', 'Nutrition'], years_experience: 6, certifications: 'NSCA-CPT 2023', bio: 'Six years coaching lifters online, mostly beginners and returners.', verification_path: '22222222-2222-2222-2222-222222222203/demo-receipt-3.png', status: 'pending', submitted_at: '2026-12-13T19:40:00Z', reviewed_at: null, review_note: null, created_at: '2026-12-12T19:40:00Z' },
    { id: 'app-2', user_id: clientIds[1], full_name: 'هالة سامي', email: 'hala@example.com', phone: null, country: 'Egypt', date_of_birth: null, specialities: ['Mobility'], years_experience: 3, certifications: null, bio: null, verification_path: null, status: 'pending', submitted_at: '2026-12-11T11:00:00Z', reviewed_at: null, review_note: null, created_at: '2026-12-11T11:00:00Z' },
    { id: 'app-3', user_id: coachIds[2], full_name: 'سارة نبيل', email: 'sara@example.com', phone: null, country: 'Egypt', date_of_birth: null, specialities: ['Mobility'], years_experience: 6, certifications: null, bio: 'Mobility and postpartum training.', verification_path: '11111111-1111-1111-1111-111111111103/demo-receipt-4.png', status: 'approved', submitted_at: '2026-11-27T09:00:00Z', reviewed_at: '2026-11-28T09:00:00Z', reviewed_by: adminId, review_note: 'Verified the certificate.', created_at: '2026-11-27T09:00:00Z' },
  ],
  platform_settings: [
    { id: 'platform', commission_percent_coach_subscription: 15, commission_percent_client_payment: 10, commission_basis: 'both', updated_at: '2026-12-13T23:10:00Z', updated_by: adminId },
  ],
  current_goal_profile: [
    { client_id: clientIds[0], goal: 'build_muscle', experience: 'intermediate', days_per_week: 4, environment: 'gym', completed_at: '2026-12-10T09:00:00Z', created_at: '2026-12-09T09:00:00Z' },
    { client_id: clientIds[1], goal: 'lose_weight', experience: 'beginner', days_per_week: 3, environment: 'home', completed_at: null, created_at: '2026-12-11T09:00:00Z' },
  ],
};

const bare = {
  ...full,
  subscriptions: [],
  payments: [],
  coach_earnings: undefined,
  platform_revenue_monthly: undefined,
  platform_settings: undefined,
  coach_applications: [],
};

const rows = mode === 'bare' ? bare : full;

// --settings=unset photographs the first-run state: no rate, no basis.
if (flag('settings', 'set') === 'unset' && rows.platform_settings) {
  rows.platform_settings = [
    {
      ...rows.platform_settings[0],
      commission_percent_coach_subscription: null,
      commission_percent_client_payment: null,
      commission_basis: null,
    },
  ];
}

function jwt() {
  const enc = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const exp = Math.floor(Date.now() / 1000) + 3600;
  return `${enc({ alg: 'HS256', typ: 'JWT' })}.${enc({ sub: adminId, role: 'authenticated', exp, email: 'admin@example.com' })}.sig`;
}

const browser = await chromium.launch();
// --motion=reduce emulates the OS reduced-motion setting; --probe prints the
// animation styles that actually landed so a claim can be checked, not assumed.
const motion = flag('motion', 'no-preference');
const probe = args.includes('--probe');
const context = await browser.newContext({
  viewport: { width, height },
  deviceScaleFactor: 2,
  reducedMotion: motion === 'reduce' ? 'reduce' : 'no-preference',
});

const stub = mode !== 'anon';

// The language is set for every capture, signed in or not, so the sign-in screen
// can be photographed in both languages too.
await context.addInitScript((value) => {
  try {
    window.localStorage.setItem('fitclub.console.locale', value);
  } catch (error) {
    /* nothing to do: English is the default anyway */
  }
}, locale);

if (stub) {
await context.addInitScript(
  ([key, token, id]) => {
    window.localStorage.setItem(
      key,
      JSON.stringify({
        access_token: token,
        refresh_token: 'stub-refresh',
        expires_at: Math.floor(Date.now() / 1000) + 3600,
        expires_in: 3600,
        token_type: 'bearer',
        user: { id, aud: 'authenticated', email: 'admin@example.com', role: 'authenticated' },
      }),
    );
  },
  [`sb-telrqjyzwazvrvrzaozf-auth-token`, jwt(), adminId],
);

await context.route('**/auth/v1/**', async (route) => {
  await route.fulfill({
    status: 200,
    contentType: 'application/json',
    body: JSON.stringify({ id: adminId, aud: 'authenticated', email: 'admin@example.com', role: 'authenticated' }),
  });
});

await context.route('**/rest/v1/**', async (route) => {
  const request = route.request();
  const url = new URL(request.url());
  const match = url.pathname.match(/\/rest\/v1\/([a-z_]+)/);
  const table = match ? match[1] : '';
  const select = url.searchParams.get('select') ?? '';
  const accept = request.headers()['accept'] ?? '';
  const wantsObject = accept.includes('object+json');
  const isHead = request.method() === 'HEAD';

  const rpc = url.pathname.match(/\/rest\/v1\/rpc\/([a-z_]+)/);
  if (rpc) {
    const args = request.postDataJSON?.() ?? {};
    if (rpc[1] === 'admin_accounts') {
      let people = rows.people ?? [];
      if (args.p_role) people = people.filter((row) => row.role === args.p_role);
      if (args.p_status) people = people.filter((row) => row.status === args.p_status);
      if (args.p_search) {
        const needle = String(args.p_search).toLowerCase();
        people = people.filter(
          (row) =>
            (row.full_name ?? '').toLowerCase().includes(needle) || (row.email ?? '').toLowerCase().includes(needle),
        );
      }
      const total = people.length;
      const from = Number(args.p_offset ?? 0);
      const to = from + Number(args.p_limit ?? 50);
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify(people.slice(from, to).map((row) => ({ ...row, total_count: total }))),
      });
    }
    if (rpc[1] === 'admin_set_role' || rpc[1] === 'admin_set_status') {
      const person = (rows.people ?? []).find((row) => row.id === args.p_user);
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ id: args.p_user, role: person?.role ?? 'client', status: person?.status ?? 'active' }),
      });
    }
    if (rpc[1] === 'review_subscription') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ id: args.p_subscription, status: args.p_decision }),
      });
    }
    if (rpc[1] === 'approve_coach_application') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify(args.p_approve ? 'approved' : 'rejected'),
      });
    }
    return route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(null) });
  }

  // --settings=unwritable answers a write with no rows, the way PostgREST does
  // when the update matches nothing: the screen has to say so, not say saved.
  if (request.method() === 'PATCH' && table === 'platform_settings') {
    const unwritable = flag('settings', 'set') === 'unwritable';
    const body = unwritable ? [] : (rows.platform_settings ?? []);
    return route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(body) });
  }

  if (request.method() === 'POST' && table === 'notifications') {
    const payload = request.postDataJSON();
    const incoming = Array.isArray(payload) ? payload : [payload];
    const now = new Date().toISOString();
    for (const row of incoming) {
      announcementRows.unshift({
        id: `n-new-${announcementRows.length + 1}`,
        user_id: row.user_id,
        kind: 'announcement',
        body: row.body,
        batch_id: row.batch_id,
        read_at: null,
        created_at: now,
      });
    }
    return route.fulfill({ status: 201, contentType: 'application/json', body: '' });
  }

  if (table === 'profiles' && select.includes('role') && select.includes('full_name') && !select.includes('created_at')) {
    return route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ id: adminId, role: mode === 'client' ? 'client' : 'admin', full_name: 'محمود محمد' }),
    });
  }

  let data = rows[table];
  if (data === undefined) {
    return route.fulfill({
      status: 404,
      contentType: 'application/json',
      body: JSON.stringify({ code: 'PGRST205', message: `Could not find the table 'public.${table}' in the schema cache` }),
    });
  }

  // PostgREST filters, the ones this console actually sends: eq., in. and not.is.null.
  for (const [key, value] of url.searchParams) {
    if (value === 'not.is.null') {
      data = data.filter((row) => row[key] !== null && row[key] !== undefined);
    } else if (value.startsWith('eq.')) {
      data = data.filter((row) => String(row[key]) === value.slice(3));
    } else if (value.startsWith('in.(')) {
      const list = value.slice(4, -1).split(',').map((item) => item.replace(/^"|"$/g, ''));
      data = data.filter((row) => list.includes(String(row[key])));
    }
  }

  // The order= params PostgREST sends, so a screenshot shows the same order the
  // database would return.
  const orderSpec = url.searchParams
    .getAll('order')
    .flatMap((value) => value.split(','))
    .map((part) => part.trim())
    .filter(Boolean)
    .map((part) => {
      const [col, ...mods] = part.split('.');
      return { col, desc: mods.includes('desc'), nullsFirst: mods.includes('nullsfirst') };
    });
  if (orderSpec.length > 0) {
    data = [...data].sort((a, b) => {
      for (const spec of orderSpec) {
        const av = a[spec.col];
        const bv = b[spec.col];
        const aNull = av === null || av === undefined;
        const bNull = bv === null || bv === undefined;
        if (aNull && bNull) continue;
        if (aNull) return spec.nullsFirst ? -1 : 1;
        if (bNull) return spec.nullsFirst ? 1 : -1;
        if (av === bv) continue;
        const cmp = av > bv ? 1 : -1;
        return spec.desc ? -cmp : cmp;
      }
      return 0;
    });
  }

  if (process.env.DEBUG_REQ) console.log('REQ', request.method(), url.pathname + url.search, '| accept:', accept.slice(0, 40), '| prefer:', request.headers()['prefer']);
  if (isHead) {
    return route.fulfill({
      status: 200,
      headers: {
        'content-type': 'application/json',
        'content-range': `*/${data.length}`,
        'access-control-expose-headers': 'content-range',
      },
      body: 'null',
    });
  }
  if (wantsObject) {
    const body = data.length > 0 ? data[0] : null;
    return route.fulfill({
      status: body ? 200 : 406,
      contentType: 'application/json',
      body: JSON.stringify(body ?? { code: 'PGRST116', message: 'no rows' }),
    });
  }
  if (process.env.DEBUG_REQ) console.log('GET-RESP', url.pathname + url.search, 'rows=', data.length);
  // A paginated list asks for a slice with a Range header. Answer with that
  // slice and report the real total, so the footer and the pager match the set.
  const total = data.length;
  let from = 0;
  let to = total - 1;
  const range = request.headers()['range'];
  const rangeMatch = range && /^(\d+)-(\d+)$/.exec(range);
  if (rangeMatch) {
    from = Number(rangeMatch[1]);
    to = Math.min(Number(rangeMatch[2]), total - 1);
  } else {
    const offset = url.searchParams.get('offset');
    const limit = url.searchParams.get('limit');
    if (offset !== null || limit !== null) {
      from = Number(offset ?? 0);
      to = limit === null ? total - 1 : Math.min(from + Number(limit) - 1, total - 1);
    }
  }
  const page = data.slice(from, to + 1);
  const window = `${from}-${Math.max(to, from)}`;
  return route.fulfill({
    status: 200,
    contentType: 'application/json',
    headers: {
      'content-range': `${window}/${total}`,
      'access-control-expose-headers': 'content-range',
    },
    body: JSON.stringify(page),
  });
});

}

if (stub) {
  await context.route('**/storage/v1/object/sign/**', async (route) => {
    const request = route.request();
    const url = new URL(request.url());
    if (request.method() === 'POST') {
      const objectPath = url.pathname.replace('/storage/v1/object/sign/', '');
      // Two fixture rows exist so both receipt states can be photographed: one
      // whose file was never uploaded, and one whose storage call fails.
      if (objectPath.includes('no-file')) {
        return route.fulfill({
          status: 400,
          contentType: 'application/json',
          body: JSON.stringify({ statusCode: '404', error: 'not_found', message: 'Object not found' }),
        });
      }
      if (objectPath.includes('broken')) {
        return route.fulfill({
          status: 500,
          contentType: 'application/json',
          body: JSON.stringify({ statusCode: '500', error: 'InternalError', message: 'upstream timed out' }),
        });
      }
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ signedURL: `/object/sign/${objectPath}?token=stub` }),
      });
    }
    // Serve the file the path names, so a card and its picture agree.
    const name = url.pathname.split('/').pop();
    const file = `/downloads/demo-receipts/${name}`;
    return route.fulfill({
      status: 200,
      contentType: 'image/png',
      body: readFileSync(existsSync(file) ? file : '/downloads/demo-receipts/demo-receipt-1.png'),
    });
  });
}

const page = await context.newPage();
const errors = [];
page.on('console', (message) => {
  if (message.type() === 'error') errors.push(message.text());
});
page.on('pageerror', (error) => errors.push(String(error)));

await page.goto(`${base}${route}`, { waitUntil: 'networkidle' });
// Long enough for the charts' entrance animations to finish, so a capture
// never catches a half-drawn area.
await page.waitForTimeout(2200);

// --fill=<selector>::<text> and --click=<selector> can be repeated; they run in
// the order they appear on the command line, so a whole flow can be photographed.
const steps = args
  .map((arg, index) => ({ arg, index }))
  .filter(({ arg }) => arg.startsWith('--fill=') || arg.startsWith('--click='))
  .sort((a, b) => a.index - b.index)
  .map(({ arg }) => {
    if (arg.startsWith('--fill=')) {
      const [selector, ...rest] = arg.slice(7).split('::');
      return { kind: 'fill', selector, value: rest.join('::') };
    }
    return { kind: 'click', selector: arg.slice(8) };
  });
for (const step of steps) {
  if (step.kind === 'fill') await page.fill(step.selector, step.value);
  else await page.click(step.selector);
  await page.waitForTimeout(700);
}
if (probe) {
  const styles = await page.evaluate(() => {
    const pick = (sel) => {
      const el = document.querySelector(sel);
      if (!el) return null;
      const cs = getComputedStyle(el);
      return { animation: cs.animationName, duration: cs.animationDuration, transition: cs.transitionDuration };
    };
    return { pageEnter: pick('.page-enter'), reveal: pick('.reveal'), staggerChild: pick('.stagger > *'), bar: pick('.grow-bar') };
  });
  console.log('MOTION', motion, JSON.stringify(styles));
}

// A sticky sidebar is captured wherever the page was scrolled to, so a full-page
// shot of a flow that clicked its way down would show the nav floating mid-page.
await page.evaluate(() => window.scrollTo(0, 0));
await page.waitForTimeout(150);
await page.screenshot({ path: out, fullPage });
console.log(`saved ${out} (${mode})`);
if (process.env.DEBUG_REQ) {
  const buttons = await page.$$eval('button', (nodes) =>
    nodes
      .filter((node) => ['Approve', 'Reject'].includes(node.textContent?.trim() ?? ''))
      .map((node) => ({ label: node.textContent?.trim(), disabled: node.disabled })),
  );
  console.log('buttons:', JSON.stringify(buttons));
}
if (errors.length > 0) console.log(`console errors:\n${errors.slice(0, 8).join('\n')}`);
await browser.close();
