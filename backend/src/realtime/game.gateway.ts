import { Logger } from '@nestjs/common';
import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayDisconnect,
  SubscribeMessage,
  WebSocketGateway,
} from '@nestjs/websockets';
import { Socket } from 'socket.io';
import { AuthService } from '../auth/auth.service';
import { TokenService } from '../auth/token.service';

@WebSocketGateway({
  namespace: '/ws/game',
  cors: { origin: false },
})
export class GameGateway implements OnGatewayConnection, OnGatewayDisconnect {
  private readonly logger = new Logger(GameGateway.name);

  constructor(
    private readonly tokenService: TokenService,
    private readonly authService: AuthService,
  ) {}

  handleConnection(client: Socket): void {
    try {
      const token = client.handshake.auth?.token;
      if (typeof token !== 'string' || !token) {
        client.disconnect(true);
        return;
      }
      const payload = this.tokenService.verifyAccessToken(token);
      if (!this.authService.isSessionActive(payload.sid)) {
        client.disconnect(true);
        return;
      }
      client.data.userId = payload.sub;
      this.logger.log(`Socket autenticado conectado: ${client.id}`);
    } catch {
      client.disconnect(true);
    }
  }

  handleDisconnect(client: Socket): void {
    this.logger.log(`Socket desconectado: ${client.id}`);
  }

  @SubscribeMessage('ping')
  handlePing(@ConnectedSocket() _client: Socket, @MessageBody() payload: { clientTs?: number }) {
    return {
      event: 'pong',
      data: {
        clientTs: payload?.clientTs ?? null,
        serverTs: Date.now(),
      },
    };
  }
}
