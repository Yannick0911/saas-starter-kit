"use client";

import dynamic from "next/dynamic";
import { Skeleton } from "@/components/Skeleton";

export const DynamicShaderBackground = dynamic(
  () => import("./ShaderBackground"),
  { 
    ssr: false, 
    loading: () => <Skeleton className="w-full h-full bg-[#1C1714]" />
  }
);
