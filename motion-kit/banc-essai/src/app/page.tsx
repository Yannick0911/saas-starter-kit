"use client";

import { useEffect } from "react";
import Lenis from "lenis";
import { HeroPlongee } from "@/components/HeroPlongee";
import { DeriveCartes } from "@/components/DeriveCartes";
import { TransitionGuillotine } from "@/components/TransitionGuillotine";
import { DiptyqueAsymetrique } from "@/components/DiptyqueAsymetrique";
import { ZoomMatiere } from "@/components/ZoomMatiere";
import { Leaf } from "lucide-react";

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
      <HeroPlongee 
        imageUrl="https://images.unsplash.com/photo-1544551763-46a013bb70d5?q=80&w=2070"
      />
      
      <DeriveCartes
        badgeText="Acte II · Atmosphères"
        headline={<>Quand les éléments dictent <span className="italic text-[#C4623C]">l&apos;architecture</span>.</>}
        bgWords={["NATURE", "SAUVAGE"]}
        quoteText="L'architecture ne s'impose pas. Elle écoute et s'incline."
        icon={Leaf}
        cards={[
          {
            image: "https://images.unsplash.com/photo-1440658172027-339fe58045b1?q=80&w=1500",
            imageLabel: "I · La Canopée",
            imageAspect: "aspect-[3/4]",
            className: "left-0 top-[2%] w-[85%] md:w-[42%] z-20",
            parallaxY: -1.8,
            parallaxRotate: -2
          },
          {
            image: "https://images.unsplash.com/photo-1471018236639-659f42fb0b25?q=80&w=1500",
            imageLabel: "II · L'Onde Miroir",
            imageAspect: "aspect-[16/9]",
            className: "right-0 top-[12%] w-[90%] md:w-[54%] z-10",
            parallaxY: 1.4,
            parallaxRotate: 1.5
          }
        ]}
      />

      <TransitionGuillotine badgeText="RUPTURE · VITESSE" />
      
      <DiptyqueAsymetrique 
        icon={Leaf}
        items={[
          {
            image: "https://images.unsplash.com/photo-1600585154340-be6161a56a0c?q=80&w=1500",
            imageLabel: "I · Bassin Miroir",
            imageAspect: "aspect-[16/9]",
            title: "Le silence est le luxe absolu.",
            text: "Dans un monde saturé de vacarme, nous offrons le privilège souverain de n'entendre que le vent."
          },
          {
            image: "https://images.unsplash.com/photo-1512917774080-9991f1c4c750?q=80&w=1500",
            imageLabel: "II · Salons Feutrés",
            imageAspect: "aspect-[4/5]",
            title: "L'artisanat élevé au rang d'œuvre.",
            text: "Chaque détail rend hommage aux matières nobles : bois fendu, nattes tressées, terre cuite."
          }
        ]}
      />

      <ZoomMatiere 
        icon={Leaf}
        layer1={{
          image: "https://images.unsplash.com/photo-1501785888041-af3ef285b470?q=80&w=1500",
          title: "Le Territoire",
          subtitle: "L'étroite bande ceinturée entre lagune douce et ressac atlantique."
        }}
        layer2={{
          image: "https://images.unsplash.com/photo-1600607686527-6fb886090705?q=80&w=1500",
          title: "L'Architecture",
          subtitle: "Toitures de chaume en porte-à-faux, bois noble et bassins miroir."
        }}
        layer3={{
          image: "https://images.unsplash.com/photo-1597404294360-feeeda04612e?q=80&w=1500",
          title: "L'Âme de la Matière",
          tags: ["Bois Brut Fumé", "Lin Tissé Main", "Laiton Martelé"]
        }}
        iris={{
          image: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?q=80&w=1500",
          tag: "Acte VI · L'Épilogue",
          title: <>Prendre le temps<br/><span className="italic text-[#ECC36F]">d&apos;habiter l&apos;instant</span>.</>,
          useShader: true
        }}
      />
      
      {/* Espace final pour scroller et observer la fin de l'animation */}
      <div className="h-[100vh] bg-[#F8F4EE] flex flex-col items-center justify-center p-8">
        <h2 className="text-4xl text-neutral-800 font-serif">Fin de l'expérience</h2>
      </div>
    </main>
  );
}
