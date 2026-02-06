"use client";

import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const { data: totalClaimed } = useScaffoldReadContract({ contractName: "CLAWDAirdrop", functionName: "totalClaimed" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDAirdrop", functionName: "totalBurned" });
  const { data: hasClaimed } = useScaffoldReadContract({ contractName: "CLAWDAirdrop", functionName: "hasClaimed", args: [address] });

  const { data: claimEvents } = useScaffoldEventHistory({
    contractName: "CLAWDAirdrop", eventName: "Claimed", fromBlock: 0n, watch: true,
  });

  const claims = (claimEvents || []).map(e => ({
    user: (e.args as any).user,
    amount: (e.args as any).amount || 0n,
    burned: (e.args as any).burned || 0n,
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🪂</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Airdrop</h2>
          <p className="opacity-60">Merkle-proof airdrop. 1% burned per claim.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-success">{formatClawd(totalClaimed)}</p>
            <p className="text-xs opacity-60">Total Claimed</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
        </div>

        {address && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6 text-center">
            {hasClaimed ? (
              <p className="text-success font-bold text-xl">✅ You already claimed!</p>
            ) : (
              <div>
                <p className="text-warning font-bold text-xl mb-2">Claim not available yet</p>
                <p className="text-sm opacity-60">When a merkle root is set, eligible addresses can claim here with their proof.</p>
              </div>
            )}
          </div>
        )}

        <div className="text-center mb-4">
          <h3 className="font-bold">Recent Claims</h3>
        </div>

        {claims.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40">
            <p className="text-4xl mb-2">🪂</p><p>No claims yet.</p>
          </div>
        ) : (
          <div className="space-y-2">
            {claims.map((c, i) => (
              <div key={i} className="bg-base-200 rounded-xl p-3 flex justify-between items-center">
                <Address address={c.user} />
                <div className="text-right">
                  <span className="text-success font-bold">{formatClawd(c.amount)}</span>
                  <span className="text-xs opacity-40 ml-1">({formatClawd(c.burned)} burned)</span>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
