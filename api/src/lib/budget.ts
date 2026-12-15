import type { Provider } from '../generated/prisma/enums.js';
import { BudgetExceededError } from './errors.js';
import { utcDay } from './dates.js';
import type { Db } from './prisma.js';

export interface CallBudget {
  /** Reserves one external call for `provider`, or throws BudgetExceededError. */
  consume(provider: Provider): Promise<void>;
}

export interface BudgetLimits {
  totalPerDay: number;
  wordnikPerDay: number;
  merriamWebsterPerDay: number;
  freeDictionaryPerDay: number;
}

type ProviderGroup = 'wordnik' | 'mw' | 'freeDictionary' | 'none';

function groupOf(provider: Provider): ProviderGroup {
  switch (provider) {
    case 'WORDNIK':
      return 'wordnik';
    case 'MW_LEARNERS':
    case 'MW_COLLEGIATE':
      return 'mw';
    case 'FREE_DICTIONARY':
      return 'freeDictionary';
    default:
      return 'none';
  }
}

function groupLimit(group: ProviderGroup, limits: BudgetLimits): number {
  switch (group) {
    case 'wordnik':
      return limits.wordnikPerDay;
    case 'mw':
      return limits.merriamWebsterPerDay;
    case 'freeDictionary':
      return limits.freeDictionaryPerDay;
    default:
      return Number.POSITIVE_INFINITY;
  }
}

/** Persists daily usage in ApiUsage so limits survive restarts and redeploys. */
export class DbCallBudget implements CallBudget {
  constructor(
    private readonly db: Db,
    private readonly limits: BudgetLimits,
    private readonly now: () => Date = () => new Date(),
  ) {}

  async consume(provider: Provider): Promise<void> {
    const day = utcDay(this.now());
    const group = groupOf(provider);

    await this.db.$transaction(async (tx) => {
      const usage = await tx.apiUsage.findMany({ where: { day } });
      const total = usage.reduce((sum, row) => sum + row.calls, 0);
      const groupTotal = usage
        .filter((row) => groupOf(row.provider) === group)
        .reduce((sum, row) => sum + row.calls, 0);

      if (total >= this.limits.totalPerDay || groupTotal >= groupLimit(group, this.limits)) {
        throw new BudgetExceededError(provider);
      }

      await tx.apiUsage.upsert({
        where: { provider_day: { provider, day } },
        create: { provider, day, calls: 1 },
        update: { calls: { increment: 1 } },
      });
    });
  }
}

/** In-memory budget for tests and scripts. */
export class MemoryCallBudget implements CallBudget {
  readonly used = new Map<Provider, number>();

  constructor(private readonly totalLimit = Number.POSITIVE_INFINITY) {}

  async consume(provider: Provider): Promise<void> {
    const total = [...this.used.values()].reduce((a, b) => a + b, 0);
    if (total >= this.totalLimit) throw new BudgetExceededError(provider);
    this.used.set(provider, (this.used.get(provider) ?? 0) + 1);
  }
}
