import { createHash, randomInt, randomUUID } from 'node:crypto';
import {
  BadRequestException,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { loadAppConfig } from '../config/app.config';
import { normalizeAngolaPhone } from './phone.validator';
import { SMS_PROVIDER_TOKEN, SmsProvider } from './sms.provider';
import { TokenService } from './token.service';

export interface UserRecord {
  id: string;
  phoneE164: string;
  username: string;
  status: 'ACTIVE' | 'SUSPENDED' | 'BANNED';
  gamesPlayed: number;
  gamesWon: number;
  rankingPoints: number;
  createdAt: string;
}

interface OtpRecord {
  codeHash: string;
  expiresAtMs: number;
  attempts: number;
  consumed: boolean;
}

interface SessionRecord {
  id: string;
  userId: string;
  refreshTokenHash: string;
  revoked: boolean;
  createdAt: string;
}

function sha256(value: string): string {
  return createHash('sha256').update(value).digest('hex');
}

@Injectable()
export class AuthService {
  private readonly config = loadAppConfig();
  private readonly otpByPhone = new Map<string, OtpRecord>();
  private readonly usersById = new Map<string, UserRecord>();
  private readonly userIdByPhone = new Map<string, string>();
  private readonly sessionsById = new Map<string, SessionRecord>();
  private readonly blockedByUser = new Map<string, Set<string>>();

  constructor(
    @Inject(SMS_PROVIDER_TOKEN) private readonly smsProvider: SmsProvider,
    private readonly tokenService: TokenService,
  ) {}

  async requestOtp(rawPhone: string): Promise<{
    phoneE164: string;
    expiresInSeconds: number;
    devOtpPreview?: string;
  }> {
    const phoneE164 = normalizeAngolaPhone(rawPhone);
    const code = String(randomInt(100000, 1000000));

    this.otpByPhone.set(phoneE164, {
      codeHash: sha256(code),
      expiresAtMs: Date.now() + this.config.otpTtlSeconds * 1000,
      attempts: 0,
      consumed: false,
    });

    await this.smsProvider.sendOtp(phoneE164, code);

    return {
      phoneE164,
      expiresInSeconds: this.config.otpTtlSeconds,
      ...(this.config.nodeEnv === 'test' ? { devOtpPreview: code } : {}),
    };
  }

  verifyOtp(rawPhone: string, code: string): {
    accessToken: string;
    refreshToken: string;
    user: UserRecord;
    isNewUser: boolean;
  } {
    const phoneE164 = normalizeAngolaPhone(rawPhone);
    const record = this.otpByPhone.get(phoneE164);

    if (!record || record.consumed) {
      throw new UnauthorizedException({
        code: 'OTP_NOT_FOUND',
        message: 'Nenhum código OTP activo encontrado. Solicite um novo código.',
      });
    }

    if (Date.now() > record.expiresAtMs) {
      throw new UnauthorizedException({
        code: 'OTP_EXPIRED',
        message: 'O código OTP expirou. Solicite um novo código.',
      });
    }

    if (record.attempts >= this.config.otpMaxAttempts) {
      throw new UnauthorizedException({
        code: 'OTP_MAX_ATTEMPTS',
        message: 'Número máximo de tentativas excedido. Solicite um novo código.',
      });
    }

    record.attempts += 1;
    if (sha256(code.trim()) !== record.codeHash) {
      throw new UnauthorizedException({
        code: 'OTP_INVALID',
        message: 'Código OTP inválido.',
      });
    }

    record.consumed = true;

    let isNewUser = false;
    let userId = this.userIdByPhone.get(phoneE164);
    let user: UserRecord;

    if (!userId) {
      isNewUser = true;
      userId = randomUUID();
      user = {
        id: userId,
        phoneE164,
        username: `jogador_${phoneE164.slice(-4)}`,
        status: 'ACTIVE',
        gamesPlayed: 0,
        gamesWon: 0,
        rankingPoints: 1000,
        createdAt: new Date().toISOString(),
      };
      this.usersById.set(userId, user);
      this.userIdByPhone.set(phoneE164, userId);
    } else {
      user = this.usersById.get(userId)!;
      if (user.status !== 'ACTIVE') {
        throw new UnauthorizedException({
          code: 'ACCOUNT_RESTRICTED',
          message: 'Conta temporariamente suspensa ou bloqueada.',
        });
      }
    }

    const sessionId = randomUUID();
    const accessToken = this.tokenService.signAccessToken(user.id, user.phoneE164, sessionId);
    const refreshToken = this.tokenService.signRefreshToken(user.id, user.phoneE164, sessionId);

    this.sessionsById.set(sessionId, {
      id: sessionId,
      userId: user.id,
      refreshTokenHash: sha256(refreshToken),
      revoked: false,
      createdAt: new Date().toISOString(),
    });

    return { accessToken, refreshToken, user, isNewUser };
  }

  refreshSession(refreshToken: string): { accessToken: string; refreshToken: string } {
    const payload = this.tokenService.verifyRefreshToken(refreshToken);
    const session = this.sessionsById.get(payload.sid);

    if (!session || session.revoked || session.refreshTokenHash !== sha256(refreshToken)) {
      if (session) session.revoked = true;
      throw new UnauthorizedException({
        code: 'SESSION_REVOKED',
        message: 'Sessão revogada ou inválida. Inicie sessão novamente.',
      });
    }

    const user = this.usersById.get(session.userId);
    if (!user || user.status !== 'ACTIVE') {
      throw new UnauthorizedException({ code: 'ACCOUNT_RESTRICTED', message: 'Conta indisponível.' });
    }

    const nextAccess = this.tokenService.signAccessToken(user.id, user.phoneE164, session.id);
    const nextRefresh = this.tokenService.signRefreshToken(user.id, user.phoneE164, session.id);
    session.refreshTokenHash = sha256(nextRefresh);

    return { accessToken: nextAccess, refreshToken: nextRefresh };
  }

  logout(sessionId: string): { revoked: boolean } {
    const session = this.sessionsById.get(sessionId);
    if (session) {
      session.revoked = true;
    }
    return { revoked: true };
  }

  isSessionActive(sessionId: string): boolean {
    const session = this.sessionsById.get(sessionId);
    return Boolean(session && !session.revoked);
  }

  getUserById(userId: string): UserRecord {
    const user = this.usersById.get(userId);
    if (!user) {
      throw new UnauthorizedException({ code: 'USER_NOT_FOUND', message: 'Utilizador não encontrado.' });
    }
    return user;
  }

  updateUsername(userId: string, username: string): UserRecord {
    const trimmed = username.trim();
    if (trimmed.length < 3 || trimmed.length > 24) {
      throw new BadRequestException({
        code: 'INVALID_USERNAME',
        message: 'O nome de utilizador deve ter entre 3 e 24 caracteres.',
      });
    }
    const user = this.getUserById(userId);
    user.username = trimmed;
    return user;
  }

  blockUser(blockerId: string, blockedId: string): { blockedCount: number } {
    if (blockerId === blockedId) {
      throw new BadRequestException({ code: 'INVALID_BLOCK', message: 'Não pode bloquear-se a si mesmo.' });
    }
    const set = this.blockedByUser.get(blockerId) ?? new Set<string>();
    set.add(blockedId);
    this.blockedByUser.set(blockerId, set);
    return { blockedCount: set.size };
  }

  recordMatchOutcome(userId: string, won: boolean, pointsDelta: number): void {
    const user = this.usersById.get(userId);
    if (!user) return;
    user.gamesPlayed += 1;
    if (won) user.gamesWon += 1;
    user.rankingPoints = Math.max(0, user.rankingPoints + pointsDelta);
  }

  listAllUsers(): UserRecord[] {
    return Array.from(this.usersById.values());
  }

  updateUserStatus(userId: string, status: UserRecord['status']): UserRecord {
    const user = this.getUserById(userId);
    user.status = status;
    if (status !== 'ACTIVE') {
      for (const session of this.sessionsById.values()) {
        if (session.userId === userId) {
          session.revoked = true;
        }
      }
    }
    return user;
  }
}
