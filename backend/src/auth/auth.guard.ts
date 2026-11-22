import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { AuthService } from './auth.service';
import { JwtPayload, TokenService } from './token.service';

export interface AuthenticatedRequest {
  headers: Record<string, string | undefined>;
  user?: JwtPayload;
}

@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly tokenService: TokenService,
    private readonly authService: AuthService,
  ) {}

  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const authHeader = req.headers['authorization'];
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new UnauthorizedException({
        code: 'MISSING_TOKEN',
        message: 'Token de autenticação ausente.',
      });
    }

    const token = authHeader.slice(7).trim();
    const payload = this.tokenService.verifyAccessToken(token);
    if (!this.authService.isSessionActive(payload.sid)) {
      throw new UnauthorizedException({
        code: 'SESSION_REVOKED',
        message: 'Sessão encerrada. Inicie sessão novamente.',
      });
    }

    req.user = payload;
    return true;
  }
}
