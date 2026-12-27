import { z } from 'zod';
import { one, q } from '../db';
import { audit, notFound } from '../util';
import { Ctx, route } from '../http';
import { invalidate } from '../cache';

const slug = z.string().regex(/^[a-z][a-z0-9_-]{1,40}$/);

/// A page an admin writes: the app shows what is here, in the reader's language,
/// and shows nothing of its own. Only published pages leave this endpoint.
route({
  method: 'get',
  path: '/api/content/pages',
  tag: 'Content',
  summary: 'The published pages, for any signed-in user',
  auth: 'any',
  cacheTtlMs: 30_000,
  handler: async () => {
    const items = await q<any>(
      `select slug, title_ar, title_en, updated_at from api.content_pages
        where published order by slug`,
    );
    return { items };
  },
});

route({
  method: 'get',
  path: '/api/content/pages/:slug',
  tag: 'Content',
  summary: 'One published page, by slug',
  auth: 'any',
  params: z.object({ slug }),
  cacheTtlMs: 30_000,
  handler: async ({ params }: Ctx) => {
    const page = await one<any>(
      `select slug, title_ar, title_en, body_ar, body_en, updated_at
         from api.content_pages where slug = $1 and published`,
      [params.slug],
    );
    if (!page) throw notFound(`No published page with the slug "${params.slug}".`);
    return { page };
  },
});

/* ------------------------------ admin ------------------------------ */

const pageBody = z.object({
  title_ar: z.string().trim().min(2).max(200),
  title_en: z.string().trim().min(2).max(200),
  body_ar: z.string().trim().min(2).max(20000),
  body_en: z.string().trim().min(2).max(20000),
  published: z.boolean().default(false),
});

route({
  method: 'put',
  path: '/api/admin/content/pages/:slug',
  tag: 'Super Admin',
  summary: 'Create or replace a page',
  description:
    'The whole page is sent, both languages. Unpublishing is a put with published false: the app then answers 404 for it rather than showing a half-written page.',
  auth: 'admin',
  params: z.object({ slug }),
  body: pageBody,
  handler: async ({ params, body, user }: Ctx) => {
    const page = await one<any>(
      `insert into api.content_pages (slug, title_ar, title_en, body_ar, body_en, published, updated_by)
       values ($1,$2,$3,$4,$5,$6,$7)
       on conflict (slug) do update set
         title_ar = excluded.title_ar,
         title_en = excluded.title_en,
         body_ar = excluded.body_ar,
         body_en = excluded.body_en,
         published = excluded.published,
         updated_by = excluded.updated_by,
         updated_at = now()
       returning *`,
      [params.slug, body.title_ar, body.title_en, body.body_ar, body.body_en, body.published, user!.id],
    );
    // The page is different now: the cached copy is what readers would still see.
    invalidate('/api/content/pages');
    await audit({
      actorId: user!.id,
      actorEmail: user!.email,
      action: 'content.put',
      entity: 'content_page',
      entityId: page.id,
      details: { slug: params.slug, published: body.published },
    });
    return { page };
  },
});

route({
  method: 'get',
  path: '/api/admin/content/pages',
  tag: 'Super Admin',
  summary: 'Every page, published or not',
  auth: 'admin',
  handler: async () => {
    const items = await q<any>(
      `select slug, title_ar, title_en, published, updated_at, updated_by
         from api.content_pages order by slug`,
    );
    return { items };
  },
});
