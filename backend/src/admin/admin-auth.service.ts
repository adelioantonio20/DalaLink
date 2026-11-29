import { createHmac, randomBytes, randomUUID, scryptSync, timingSafeEqual } from 'node:crypto';
import { Injectable, UnauthorizedException } from '@nestjs/common';
import { AuditService } from '../audit/audit.service';
import { loadAppConfig } from '../config/app.config';

export type AdminRole = 'SUPER_ADMIN' | 'MODERATOR' | 'SUPPORT' | 'AUDITOR';

export interface AdminUserRecord {
  id: string;
  email: string;
  fullName: string;
  role: AdminRole;
  passwordHash: string;
  isActive: boolean;
  createdAt: string;
}

export interface AdminJwtPayload {
  sub: string;
  email: string;
  role: AdminRole;
  typ: 'admin_access';
  iat: number;
  exp: number;
}

function hashPassword(password: string): string {
  const salt = randomBytes(16).toString('hex');
  const derived = scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${derived}`;
}

function verifyPassword(password: string, storedHash: string): boolean {
  const [salt, expectedHex] = storedHash.split(':');
  if (!salt || !expectedHex) return false;
  const actual = scryptSync(password, salt, 64);
  const expected = Buffer.from(expectedHex, 'hex');
  return actual.length === expected.length && timingSafeEqual(actual, expected);
}

@Injectable()
export class AdminAuthService {
  private readonly config = loadAppConfig();
  private readonly adminsByEmail = new Map<string, AdminUserRecord>();

  constructor(private readonly auditService: AuditService) {
    this.bootstrapInitialAdmins();
  }

  private bootstrapInitialAdmins(): void {
    const envEmail = process.env.ADMIN_BOOTSTRAP_EMAIL;
    const envPassword = process.env.ADMIN_BOOTSTRAP_PASSWORD;

    if (envEmail && envPassword) {
      this.registerAdmin(envEmail, envPassword, 'Administrador Principal', 'SUPER_ADMIN');
      return;
    }

    // Contas de teste/desenvolvimento criadas apenas fora de produção (zero credenciais fixas em prod)
    if (this.config.nodeEnv !== 'production') {
      this.registerAdmin('admin@naoteerrites.ao', 'AdminDev#2026!', 'Admin Principal (Dev)', 'SUPER_ADMIN');
      this.registerAdmin('auditor@naoteerrites.ao', 'AuditorDev#2026!', 'Auditor (Dev)', 'AUDITOR');
    }
  }

  registerAdmin(email: string, password: string, fullName: string, role: AdminRole): AdminUserRecord {
    const normalized = email.trim().toLowerCase();
    const record: AdminUserRecord = {
      id: randomUUID(),
      email: normalized,
      fullName,
      role,
      passwordHash: hashPassword(password),
      isActive: true,
      createdAt: new Date().toISOString(),
    };
    this.adminsByEmail.set(normalized, record);
    return record;
  }

  login(email: string, password: string): {
    accessToken: string;
    admin: Omit<AdminUserRecord, 'passwordHash'>;
  } {
    const admin = this.adminsByEmail.get(email.trim().toLowerCase());
    if (!admin || !admin.isActive || !verifyPassword(password, admin.passwordHash)) {
      throw new UnauthorizedException({
        code: 'INVALID_ADMIN_CREDENTIALS',
        message: 'Credenciais administrativas inválidas.',
      });
    }

    const accessToken = this.signAdminToken(admin);
    this.auditService.record({
      actorType: 'ADMIN',
      actorId: admin.id,
      action: 'ADMIN_LOGIN',
      targetType: 'ADMIN_USER',
      targetId: admin.id,
      metadata: { email: admin.email, role: admin.role },
    });

    const { passwordHash: _ignored, ...safeAdmin } = admin;
    return { accessToken, admin: safeAdmin };
  }

  verifyAdminToken(token: string): AdminJwtPayload {
    const parts = token.split('.');
    if (parts.length !== 3) {
      throw new UnauthorizedException({ code: 'MALFORMED_ADMIN_TOKEN', message: 'Token administrativo inválido.' });
    }
    const [headerB64, payloadB64, sigB64] = parts;
    const secret = `${this.config.jwtAccessSecret}:admin`;
    const expectedSig = createHmac('sha256', secret).update(`${headerB64}.${payloadB64}`).digest();
    const providedSig = Buffer.from(sigB64, 'base64url');

    if (expectedSig.length !== providedSig.length || !timingSafeEqual(expectedSig, providedSig)) {
      throw new UnauthorizedException({ code: 'INVALID_ADMIN_TOKEN', message: 'Assinatura administrativa inválida.' });
    }

    const parsed = JSON.parse(Buffer.from(payloadB64, 'base64url').toString('utf8')) as AdminJwtPayload;
    if (parsed.typ !== 'admin_access' || parsed.exp <= Math.floor(Date.now() / 1000)) {
      throw new UnauthorizedException({ code: 'ADMIN_TOKEN_EXPIRED', message: 'Sessão administrativa expirada.' });
    }
    return parsed;
  }

  private signAdminToken(admin: AdminUserRecord): string {
    const now = Math.floor(Date.now() / 1000);
    const header = Buffer.from(JSON.stringify({ alg: 'HS256', typ: 'JWT' })).toString('base64url');
    const payload = Buffer.from(
      JSON.stringify({
        sub: admin.id,
        email: admin.email,
        role: admin.role,
        typ: 'admin_access',
        iat: now,
        exp: now + 3600,
      }),
    ).toString('base64url');
    const secret = `${this.config.jwtAccessSecret}:admin`;
    const sig = createHmac('sha256', secret).update(`${header}.${payload}`).digest('base64url');
    return `${header}.${payload}.${sig}`;
  }
}
