; ModuleID = 'evolve/whole/feasibility/f1-f3/work/cpp/FRA.orig.cpp'
source_filename = "evolve/whole/feasibility/f1-f3/work/cpp/FRA.orig.cpp"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: mustprogress noinline nounwind uwtable
define dso_local double @ep_FRA(double noundef %0, double noundef %1, double noundef %2, double noundef %3, double noundef %4, double noundef %5, double noundef %6, double noundef %7, double noundef %8, double noundef %9, double noundef %10, double noundef %11, double noundef %12) #0 {
  %14 = alloca double, align 8
  %15 = alloca double, align 8
  %16 = alloca double, align 8
  %17 = alloca double, align 8
  %18 = alloca double, align 8
  %19 = alloca double, align 8
  %20 = alloca double, align 8
  %21 = alloca double, align 8
  %22 = alloca double, align 8
  %23 = alloca double, align 8
  %24 = alloca double, align 8
  %25 = alloca double, align 8
  %26 = alloca double, align 8
  %27 = alloca double, align 8
  %28 = alloca double, align 8
  %29 = alloca double, align 8
  %30 = alloca double, align 8
  store double %0, ptr %14, align 8
  store double %1, ptr %15, align 8
  store double %2, ptr %16, align 8
  store double %3, ptr %17, align 8
  store double %4, ptr %18, align 8
  store double %5, ptr %19, align 8
  store double %6, ptr %20, align 8
  store double %7, ptr %21, align 8
  store double %8, ptr %22, align 8
  store double %9, ptr %23, align 8
  store double %10, ptr %24, align 8
  store double %11, ptr %25, align 8
  store double %12, ptr %26, align 8
  store double 1.000000e+00, ptr %27, align 8
  %31 = load double, ptr %17, align 8
  %32 = load double, ptr %18, align 8
  %33 = load double, ptr %14, align 8
  %34 = fmul double %32, %33
  %35 = fadd double %31, %34
  %36 = load double, ptr %19, align 8
  %37 = load double, ptr %14, align 8
  %38 = fmul double %36, %37
  %39 = load double, ptr %14, align 8
  %40 = fmul double %38, %39
  %41 = fadd double %35, %40
  store double %41, ptr %28, align 8
  %42 = load double, ptr %20, align 8
  %43 = load double, ptr %21, align 8
  %44 = load double, ptr %14, align 8
  %45 = fmul double %43, %44
  %46 = fadd double %42, %45
  %47 = load double, ptr %21, align 8
  %48 = load double, ptr %14, align 8
  %49 = fmul double %47, %48
  %50 = load double, ptr %14, align 8
  %51 = fmul double %49, %50
  %52 = fadd double %46, %51
  store double %52, ptr %29, align 8
  %53 = load double, ptr %23, align 8
  %54 = load double, ptr %24, align 8
  %55 = load double, ptr %14, align 8
  %56 = fmul double %54, %55
  %57 = fadd double %53, %56
  %58 = load double, ptr %24, align 8
  %59 = load double, ptr %14, align 8
  %60 = fmul double %58, %59
  %61 = load double, ptr %14, align 8
  %62 = fmul double %60, %61
  %63 = fadd double %57, %62
  store double %63, ptr %30, align 8
  %64 = load double, ptr %26, align 8
  %65 = fmul double 9.807000e+00, %64
  %66 = load double, ptr %26, align 8
  %67 = fmul double %65, %66
  %68 = load double, ptr %16, align 8
  %69 = fmul double %67, %68
  %70 = load double, ptr %15, align 8
  %71 = fmul double %69, %70
  %72 = load double, ptr %15, align 8
  %73 = fmul double %71, %72
  %74 = load double, ptr %15, align 8
  %75 = fmul double %73, %74
  %76 = load double, ptr %29, align 8
  %77 = fmul double %75, %76
  %78 = load double, ptr %30, align 8
  %79 = load double, ptr %28, align 8
  %80 = fmul double %78, %79
  %81 = load double, ptr %14, align 8
  %82 = fmul double %80, %81
  %83 = load double, ptr %27, align 8
  %84 = fmul double %82, %83
  %85 = load double, ptr %27, align 8
  %86 = fmul double %84, %85
  %87 = fdiv double %77, %86
  ret double %87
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
