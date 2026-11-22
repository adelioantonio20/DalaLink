import { Module } from '@nestjs/common';
import { AuthController } from './auth.controller';
import { AuthGuard } from './auth.guard';
import { AuthService } from './auth.service';
import { ConsoleSmsProvider, SMS_PROVIDER_TOKEN } from './sms.provider';
import { TokenService } from './token.service';

@Module({
  controllers: [AuthController],
  providers: [
    AuthService,
    TokenService,
    AuthGuard,
    {
      provide: SMS_PROVIDER_TOKEN,
      useClass: ConsoleSmsProvider,
    },
  ],
  exports: [AuthService, TokenService, AuthGuard],
})
export class AuthModule {}
