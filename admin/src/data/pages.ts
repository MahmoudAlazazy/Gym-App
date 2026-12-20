import { api } from '../lib/api';

/** One page the app shows: the legal and support text an admin writes. */
export interface ContentPageRow {
  slug: string;
  title_ar: string;
  title_en: string;
  published: boolean;
  updated_at: string;
}

export interface ContentPageDraft {
  title_ar: string;
  title_en: string;
  body_ar: string;
  body_en: string;
  published: boolean;
}

export interface ContentPage extends ContentPageRow {
  body_ar: string;
  body_en: string;
}

/** Every page, published or not: what the console lists. */
export async function readPages(): Promise<ContentPageRow[]> {
  const data = await api.get<{ items: ContentPageRow[] }>('/api/v1/admin/content/pages');
  return data.items;
}

/** One page with its body, read from the public endpoint the app itself uses. */
export async function readPage(slug: string): Promise<ContentPage | null> {
  try {
    const data = await api.get<{ page: ContentPage }>(`/api/v1/content/pages/${slug}`);
    return data.page;
  } catch (error) {
    // A page that has never been published is a 404 here, which is not a fault.
    if ((error as Error).message.toLowerCase().includes('404')) return null;
    return null;
  }
}

/** Creates or replaces the whole page: both languages, and the published flag. */
export async function savePage(slug: string, draft: ContentPageDraft): Promise<ContentPage> {
  const data = await api.put<{ page: ContentPage }>(`/api/v1/admin/content/pages/${slug}`, draft);
  return data.page;
}
