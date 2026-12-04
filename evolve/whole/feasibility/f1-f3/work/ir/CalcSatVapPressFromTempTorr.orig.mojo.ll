; ModuleID = 'CalcSatVapPressFromTempTorr.orig.mojo'
source_filename = "CalcSatVapPressFromTempTorr.orig.mojo"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

define internal double @"CalcSatVapPressFromTempTorr.orig::libm_exp(::SIMD[DType.float64, 1])"(double noundef %0) #0 {
  %2 = alloca double, i64 1, align 8
  call void @llvm.lifetime.end.p0(ptr %2)
  call void @llvm.lifetime.start.p0(ptr %2)
  store double %0, ptr %2, align 8
  br label %3

3:                                                ; preds = %1
  %4 = call double @exp(double %0)
  br label %5

5:                                                ; preds = %3
  %6 = phi double [ %4, %3 ]
  call void @llvm.lifetime.end.p0(ptr %2)
  ret double %6
}

define dso_local double @ep_CalcSatVapPressFromTempTorr(double noundef %0) #0 {
  %2 = fadd double %0, 2.350000e+02
  %3 = fdiv double f0x40AF7C5DB22D0E56, %2
  %4 = fsub double 1.866860e+01, %3
  %5 = tail call double @"CalcSatVapPressFromTempTorr.orig::libm_exp(::SIMD[DType.float64, 1])"(double %4)
  ret double %5
}

declare double @exp(double) #0

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(ptr captures(none)) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(ptr captures(none)) #1

attributes #0 = { "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }

!llvm.module.flags = !{!0}

!0 = !{i32 2, !"Debug Info Version", i32 3}
