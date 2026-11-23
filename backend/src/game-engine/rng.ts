import { randomInt } from 'node:crypto';

export interface DiceRng {
  roll(sides: number): number;
}

/**
 * Gerador criptograficamente seguro do servidor (PRD Secção 8 / SECURITY.md).
 * Nunca utiliza Math.random().
 */
export class CryptoDiceRng implements DiceRng {
  roll(sides = 6): number {
    if (!Number.isInteger(sides) || sides < 2) {
      throw new Error(`Número de faces de dado inválido: ${sides}`);
    }
    return randomInt(1, sides + 1);
  }
}

/**
 * Gerador determinístico exclusivo para testes automatizados e validação de replay.
 */
export class SequenceTestRng implements DiceRng {
  private cursor = 0;

  constructor(private readonly values: readonly number[]) {
    if (values.length === 0) {
      throw new Error('SequenceTestRng requer pelo menos um valor.');
    }
  }

  roll(_sides = 6): number {
    const val = this.values[this.cursor % this.values.length];
    this.cursor += 1;
    return val;
  }
}
