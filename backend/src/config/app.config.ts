import { randomBytes } from 'node:crypto';

export interface AppConfig {
  nodeEnv: string;
  port: number;
  jwtAccessSecret: string;
  jwtRefreshSecret: string;
  jwtAccessTtlSeconds: number;
  jwtRefreshTtlSeconds: number;
  otpTtlSeconds: number;
  otpMaxAttempts: number;
  financialModuleEnabled: false;
}

let cachedDevAccessSecret: string | null = null;
let cachedDevRefreshSecret: string | null = null;

function resolveSecret(envName: string, kind: 'access' | 'refresh', nodeEnv: string): string {
  const value = process.env[envName];
  if (value && value.length >= 32) {
    return value;
  }
  if (nodeEnv === 'production') {
    throw new Error(`Variável obrigatória ${envName} ausente ou demasiado curta em produção.`);
  }
  if (kind === 'access') {
    cachedDevAccessSecret ??= randomBytes(32).toString('hex');
    return cachedDevAccessSecret;
  }
  cachedDevRefreshSecret ??= randomBytes(32).toString('hex');
  return cachedDevRefreshSecret;
}

export function loadAppConfig(): AppConfig {
  const nodeEnv = process.env.NODE_ENV ?? 'development';

  if (process.env.FEATURE_FINANCIAL_MODULE_ENABLED === 'true') {
    throw new Error(
      'Bloqueio de conformidade (ADR-005): A componente financeira (Fase 7) está estritamente proibida no MVP até autorização jurídica e licenciamento pelo ISJ.',
    );
  }

  return {
    nodeEnv,
    port: Number(process.env.APP_PORT ?? 3000),
    jwtAccessSecret: resolveSecret('JWT_ACCESS_SECRET', 'access', nodeEnv),
    jwtRefreshSecret: resolveSecret('JWT_REFRESH_SECRET', 'refresh', nodeEnv),
    jwtAccessTtlSeconds: Number(process.env.JWT_ACCESS_TTL_SECONDS ?? 900),
    jwtRefreshTtlSeconds: Number(process.env.JWT_REFRESH_TTL_SECONDS ?? 2592000),
    otpTtlSeconds: Number(process.env.OTP_TTL_SECONDS ?? 300),
    otpMaxAttempts: Number(process.env.OTP_MAX_ATTEMPTS ?? 5),
    financialModuleEnabled: false,
  };
}
