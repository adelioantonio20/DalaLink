import { Injectable, Logger } from '@nestjs/common';
import { maskPhoneForLogs } from './phone.validator';

export interface SmsProvider {
  sendOtp(phoneE164: string, code: string): Promise<void>;
}

export const SMS_PROVIDER_TOKEN = 'SMS_PROVIDER';

/**
 * Provedor de desenvolvimento local: nunca envia SMS reais nem expõe números completos nos logs.
 * Em staging/produção é substituído via DI por Infobip / Africa's Talking / gateway local Angola.
 */
@Injectable()
export class ConsoleSmsProvider implements SmsProvider {
  private readonly logger = new Logger(ConsoleSmsProvider.name);

  async sendOtp(phoneE164: string, code: string): Promise<void> {
    if (process.env.NODE_ENV === 'production') {
      throw new Error('ConsoleSmsProvider não pode ser usado em produção.');
    }
    this.logger.log(
      `[DEV OTP] Código gerado para ${maskPhoneForLogs(phoneE164)} (comprimento: ${code.length})`,
    );
  }
}
