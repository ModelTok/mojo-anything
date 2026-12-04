; ModuleID = 'evolve/whole/feasibility/f1-f3/work/cpp/InterpolateBetweenFourValues.orig.cpp'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/InterpolateBetweenFourValues.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_InterpolateBetweenFourValues(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7, double noundef %8, double noundef %9) #0 {
  %11 = alloca double, align 8
  %12 = alloca double, align 8
  %13 = alloca double, align 8
  %14 = alloca double, align 8
  %15 = alloca double, align 8
  %16 = alloca double, align 8
  %17 = alloca double, align 8
  %18 = alloca double, align 8
  %19 = alloca double, align 8
  %20 = alloca double, align 8
  %21 = alloca double, align 8
  store double %0, ptr %11, align 8
  store double %1, ptr %12, align 8
  store double %2, ptr %13, align 8
  store double %3, ptr %14, align 8
  store double %4, ptr %15, align 8
  store double %5, ptr %16, align 8
  store double %6, ptr %17, align 8
  store double %7, ptr %18, align 8
  store double %8, ptr %19, align 8
  store double %9, ptr %20, align 8
  %22 = load double, ptr %17, align 8
  %23 = load double, ptr %14, align 8
  %24 = load double, ptr %13, align 8
  %25 = fsub double %23, %24
  %26 = load double, ptr %16, align 8
  %27 = load double, ptr %15, align 8
  %28 = fsub double %26, %27
  %29 = fmul double %25, %28
  %30 = fdiv double %22, %29
  %31 = load double, ptr %14, align 8
  %32 = load double, ptr %11, align 8
  %33 = fsub double %31, %32
  %34 = fmul double %30, %33
  %35 = load double, ptr %16, align 8
  %36 = load double, ptr %12, align 8
  %37 = fsub double %35, %36
  %38 = fmul double %34, %37
  %39 = load double, ptr %19, align 8
  %40 = load double, ptr %14, align 8
  %41 = load double, ptr %13, align 8
  %42 = fsub double %40, %41
  %43 = load double, ptr %16, align 8
  %44 = load double, ptr %15, align 8
  %45 = fsub double %43, %44
  %46 = fmul double %42, %45
  %47 = fdiv double %39, %46
  %48 = load double, ptr %11, align 8
  %49 = load double, ptr %13, align 8
  %50 = fsub double %48, %49
  %51 = fmul double %47, %50
  %52 = load double, ptr %16, align 8
  %53 = load double, ptr %12, align 8
  %54 = fsub double %52, %53
  %55 = fmul double %51, %54
  %56 = fadd double %38, %55
  %57 = load double, ptr %18, align 8
  %58 = load double, ptr %14, align 8
  %59 = load double, ptr %13, align 8
  %60 = fsub double %58, %59
  %61 = load double, ptr %16, align 8
  %62 = load double, ptr %15, align 8
  %63 = fsub double %61, %62
  %64 = fmul double %60, %63
  %65 = fdiv double %57, %64
  %66 = load double, ptr %14, align 8
  %67 = load double, ptr %11, align 8
  %68 = fsub double %66, %67
  %69 = fmul double %65, %68
  %70 = load double, ptr %12, align 8
  %71 = load double, ptr %15, align 8
  %72 = fsub double %70, %71
  %73 = fmul double %69, %72
  %74 = fadd double %56, %73
  %75 = load double, ptr %20, align 8
  %76 = load double, ptr %14, align 8
  %77 = load double, ptr %13, align 8
  %78 = fsub double %76, %77
  %79 = load double, ptr %16, align 8
  %80 = load double, ptr %15, align 8
  %81 = fsub double %79, %80
  %82 = fmul double %78, %81
  %83 = fdiv double %75, %82
  %84 = load double, ptr %11, align 8
  %85 = load double, ptr %13, align 8
  %86 = fsub double %84, %85
  %87 = fmul double %83, %86
  %88 = load double, ptr %12, align 8
  %89 = load double, ptr %15, align 8
  %90 = fsub double %88, %89
  %91 = fmul double %87, %90
  %92 = fadd double %74, %91
  store double %92, ptr %21, align 8
  %93 = load double, ptr %21, align 8
  ret double %93
}

attributes #0 = { mustprogress noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock ea395ac6404d6e02629177af708e8855d6389063)"}
