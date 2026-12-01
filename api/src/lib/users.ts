import type { User } from '@prisma/client';

export function serializeUser(u: User) {
  return {
    id: u.id,
    role: u.role,
    name: u.name,
    email: u.email,
    phone: u.phone,
    createdAt: u.createdAt.toISOString(),
    businessName: u.businessName,
    profession: u.profession,
    address: u.address,
    about: u.about,
    slug: u.slug,
    listed: u.listed,
  };
}

export function slugify(text: string): string {
  const slug = text
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 50);
  return slug || 'profissional';
}

/** Horário padrão do profissional: seg–sex 09–18, sáb 09–13, domingo fechado. */
export function defaultWorkingHours() {
  return [0, 1, 2, 3, 4, 5, 6].map((weekday) => {
    if (weekday === 0) return { weekday, startTime: null, endTime: null };
    if (weekday === 6) return { weekday, startTime: '09:00', endTime: '13:00' };
    return { weekday, startTime: '09:00', endTime: '18:00' };
  });
}
