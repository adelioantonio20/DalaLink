import { BadRequestException } from '@nestjs/common';

const ANGOLA_E164_REGEX = /^\+2449\d{8}$/;

/**
 * Normaliza e valida números móveis angolanos para formato E.164 (+2449XXXXXXXX).
 */
export function normalizeAngolaPhone(rawPhone: string): string {
  const cleaned = rawPhone.replace(/[\s\-().]/g, '');
  let candidate = cleaned;

  if (/^9\d{8}$/.test(cleaned)) {
    candidate = `+244${cleaned}`;
  } else if (/^2449\d{8}$/.test(cleaned)) {
    candidate = `+${cleaned}`;
  } else if (/^002449\d{8}$/.test(cleaned)) {
    candidate = `+${cleaned.slice(2)}`;
  }

  if (!ANGOLA_E164_REGEX.test(candidate)) {
    throw new BadRequestException({
      code: 'INVALID_ANGOLA_PHONE',
      message: 'Número de telefone angolano inválido. Use o formato +244 9XXXXXXXX.',
    });
  }

  return candidate;
}

export function maskPhoneForLogs(phoneE164: string): string {
  if (phoneE164.length < 7) return '***';
  return `${phoneE164.slice(0, 7)}***${phoneE164.slice(-2)}`;
}
