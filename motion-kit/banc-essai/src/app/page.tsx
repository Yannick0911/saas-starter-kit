"use client";

import { useEffect } from "react";
import Lenis from "lenis";
import { HeroPlongee } from "@/components/HeroPlongee";
import { TransitionGuillotine } from "@/components/TransitionGuillotine";

export default function Home() {
  useEffect(() => {
    const lenis = new Lenis({
      duration: 1.2,
      easing: (t) => Math.min(1, 1.001 - Math.pow(2, -10 * t)),
      orientation: "vertical",
      gestureOrientation: "vertical",
      smoothWheel: true,
      wheelMultiplier: 1,
      touchMultiplier: 2,
    });

    function raf(time: number) {
      lenis.raf(time);
      requestAnimationFrame(raf);
    }
    requestAnimationFrame(raf);

    return () => lenis.destroy();
  }, []);

  return (
    <main className="min-h-screen bg-[#F8F4EE]">
      <HeroPlongee />
      <TransitionGuillotine />
      
      {/* Espace pour scroller et observer la fin de l'animation */}
      <div className="h-[200vh] bg-[#F8F4EE] flex flex-col items-center justify-center p-8">
        <h2 className="text-4xl text-neutral-800">Suite de la page...</h2>
      </div>
    </main>
  );
}
