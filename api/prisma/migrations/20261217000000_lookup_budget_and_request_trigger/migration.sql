-- AlterEnum
ALTER TYPE "JobTrigger" ADD VALUE 'REQUEST';

-- AlterTable
ALTER TABLE "ApiUsage" DROP CONSTRAINT "ApiUsage_pkey",
ADD COLUMN     "pool" TEXT NOT NULL DEFAULT 'daily',
ADD CONSTRAINT "ApiUsage_pkey" PRIMARY KEY ("provider", "day", "pool");

