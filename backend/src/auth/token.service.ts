import { createHmac, timingSafeEqual } from 'node:crypto';
import { Injectable, UnauthorizedException } from '@nestjs/common';
import { loadAppConfig } from '../config/app.config';

export interface JwtPayload {
  sub: string;
  phone: string;
  sid: string;
  typ: 'access' | 'refresh';
  iat: number;
  exp: number;
}

function base64UrlEncode(input: string | Buffer): string {
  return Buffer.from(input).toString('base64url');
}

function base64UrlDecode(input: string): string {
  return Buffer.from(input, 'base64url').toString('utf8');
}

@Injectable()
export class TokenService {
  private readonly config = loadAppConfig();

  signAccessToken(userId: string, phoneE164: string, sessionId: string): string {
    return this.sign(
      { sub: userId, phone: phoneE164, sid: sessionId, typ: 'access' },
      this.config.jwtAccessSecret,
      this.config.jwtAccessTtlSeconds,
    );
  }

  signRefreshToken(userId: string, phoneE164: string, sessionId: string): string {
    return this.sign(
      { sub: userId, phone: phoneE164, sid: sessionId, typ: 'refresh' },
      this.config.jwtRefreshSecret,
      this.config.jwtRefreshTtlSeconds,
    );
  }

  verifyAccessToken(token: string): JwtPayload {
    const payload = this.verify(token, this.config.jwtAccessSecret);
    if (payload.typ !== 'access') {
      throw new UnauthorizedException({ code: 'INVALID_TOKEN_TYPE', message: 'Token de acesso inválido.' });
    }
    return payload;
  }

  verifyRefreshToken(token: string): JwtPayload {
    const payload = this.verify(token, this.config.jwtRefreshSecret);
    if (payload.typ !== 'refresh') {
      throw new UnauthorizedException({ code: 'INVALID_TOKEN_TYPE', message: 'Refresh token inválido.' });
    }
    return payload;
  }

  private sign(
    claims: Omit<JwtPayload, 'iat' | 'exp'>,
    secret: string,
    ttlSeconds: number,
  ): string {
    const now = Math.floor(Date.now() / 1000);
    const header = base64UrlEncode(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
    const payload = base64UrlEncode(JSON.stringify({ ...claims, iat: now, exp: now + ttlSeconds }));
    const signingInput = `${header}.${payload}`;
    const signature = createHmac('sha256', secret).update(signingInput).digest('base64url');
    return `${signingInput}.${signature}`;
  }

  private verify(token: string, secret: string): JwtPayload {
    const parts = token.split('.');
    if (parts.length !== 3) {
      throw new UnauthorizedException({ code: 'MALFORMED_TOKEN', message: 'Token malformado.' });
    }
    const [headerB64, payloadB64, sigB64] = parts;
    const expectedSig = createHmac('sha256', secret).update(`${headerB64}.${payloadB64}`).digest();
    const providedSig = Buffer.from(sigB64, 'base64url');

    if (expectedSig.length !== providedSig.length || !timingSafeEqual(expectedSig, providedSig)) {
      throw new UnauthorizedException({ code: 'INVALID_SIGNATURE', message: 'Assinatura de token inválida.' });
    }

    const parsed = JSON.parse(base64UrlDecode(payloadB64)) as JwtPayload;
    const now = Math.floor(Date.now() / 1000);
    if (parsed.exp <= now) {
      throw new UnauthorizedException({ code: 'TOKEN_EXPIRED', message: 'Sessão expirada.' });
    }
    return parsed;
  }
}
