import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  SetMetadata,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AdminAuthService, AdminJwtPayload, AdminRole } from './admin-auth.service';

export const ADMIN_ROLES_KEY = 'admin_roles';
export const AdminRoles = (...roles: AdminRole[]) => SetMetadata(ADMIN_ROLES_KEY, roles);

export interface AdminAuthenticatedRequest {
  headers: Record<string, string | undefined>;
  admin?: AdminJwtPayload;
}

@Injectable()
export class AdminRbacGuard implements CanActivate {
  constructor(
    private readonly adminAuthService: AdminAuthService,
    private readonly reflector: Reflector,
  ) {}

  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest<AdminAuthenticatedRequest>();
    const authHeader = req.headers['authorization'];
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new UnauthorizedException({
        code: 'MISSING_ADMIN_TOKEN',
        message: 'Autenticação administrativa obrigatória.',
      });
    }

    const token = authHeader.slice(7).trim();
    const admin = this.adminAuthService.verifyAdminToken(token);
    req.admin = admin;

    const requiredRoles = this.reflector.getAllAndOverride<AdminRole[]>(ADMIN_ROLES_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);

    if (requiredRoles && requiredRoles.length > 0 && !requiredRoles.includes(admin.role)) {
      throw new ForbiddenException({
        code: 'INSUFFICIENT_ADMIN_ROLE',
        message: `Permissão insuficiente para o perfil ${admin.role}.`,
      });
    }

    return true;
  }
}
