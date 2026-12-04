"""The 20 F1 functions: C++ text extracted from EnergyPlus (bodies copied verbatim, comments
dropped, namespaces flattened to an extern "C" name) and the stored Mojo body from bodies.json.

Each entry: id, name, C++ parameter list, C++ return type, C++ body, number of double params,
result kind ('f64' or 'bool'), and the mutation (old, new) applied to both sides for the controls.
The Mojo body is read from bodies.json at generation time, never retyped here.
"""

# name -> (fid, cpp params, cpp ret, cpp body, nargs, mutant (old, new) on the C++ text, same on Mojo)
FUNCS = [
    ("F6358", "InterpSw", "double SwitchFac, double A, double B", "double",
     "double locSwitchFac = std::clamp(SwitchFac, 0.0, 1.0);\n return (1.0 - locSwitchFac) * A + locSwitchFac * B;",
     ("locSwitchFac * B", "locSwitchFac - B"), ("locSwitchFac * p_B", "locSwitchFac - p_B")),
    ("F5162", "CalcTransMTActualEnthalpyChange", "double hCompInHP, double hGasCoolerOut, double delHSubcoolerDis", "double",
     "return hCompInHP - (hGasCoolerOut + delHSubcoolerDis);",
     ("hGasCoolerOut + delH", "hGasCoolerOut - delH"), ("p_hGasCoolerOut + p_delH", "p_hGasCoolerOut - p_delH")),
    ("F3163", "air_dynamic_viscosity", "double T", "double",
     "return 1.71432e-5 + 4.828e-8 * T;",
     ("1.71432e-5 +", "1.71432e-5 -"), ("1.71432e-5 +", "1.71432e-5 -")),
    ("F4965", "Fahrenheit2Celsius", "double F", "double",
     "return (F - 32.0) * 5.0 / 9.0;",
     ("(F - 32.0)", "(F + 32.0)"), ("(p_F - 32.0)", "(p_F + 32.0)")),
    ("F6255", "FRA", "double TM, double T, double DT, double AK, double BK, double CK, double ACP, double BCP, double CCP, double AVISC, double BVISC, double CVISC, double RHOGAS", "double",
     "Real64 Z = 1.0;\n Real64 K = AK + BK * TM + CK * TM * TM;\n Real64 CP = ACP + BCP * TM + BCP * TM * TM;\n"
     " Real64 VISC = AVISC + BVISC * TM + BVISC * TM * TM;\n"
     " return (Constant::Gravity * RHOGAS * RHOGAS * DT * T * T * T * CP) / (VISC * K * TM * Z * Z);",
     ("AK + BK", "AK - BK"), ("p_AK + p_BK", "p_AK - p_BK")),
    ("F5678", "MakeUpWaterVolFunct", "double MakeUpWaterMass, double Density", "double",
     "return MakeUpWaterMass / Density;",
     ("MakeUpWaterMass / Density", "MakeUpWaterMass + Density"), ("p_MakeUpWaterMass / p_Density", "p_MakeUpWaterMass + p_Density")),
    ("F6246", "VB_SLAT_RADIUS_RATIO", "double W, double C", "double",
     "if (C <= 0.0 || W <= 0.0) {\n return 0.0;\n }\n Real64 CX = min(C, W / 2.001);\n return 2.0 * W * CX / (CX * CX + W * W / 4);",
     ("CX * CX + W", "CX * CX - W"), ("CX * CX + p_W", "CX * CX - p_W")),
    ("F4721", "WaterConversionFunct", "double WaterTotal, double ConversionFactor", "double",
     "return WaterTotal / ConversionFactor;",
     ("WaterTotal / ConversionFactor", "WaterTotal - ConversionFactor"), ("p_WaterTotal / p_ConversionFactor", "p_WaterTotal - p_ConversionFactor")),
    ("F5348", "interpSetPoint", "double LowVal, double HighVal, double RefVal, double SetptAtLowVal, double SetptAtHighVal", "double",
     "if (LowVal >= HighVal) {\n return 0.5 * (SetptAtLowVal + SetptAtHighVal);\n }\n if (RefVal <= LowVal) {\n return SetptAtLowVal;\n }\n"
     " if (RefVal >= HighVal) {\n return SetptAtHighVal;\n }\n"
     " return SetptAtLowVal - ((RefVal - LowVal) / (HighVal - LowVal)) * (SetptAtLowVal - SetptAtHighVal);",
     ("0.5 * (SetptAtLowVal + SetptAtHighVal)", "0.5 * (SetptAtLowVal - SetptAtHighVal)"),
     ("0.5 * (p_SetptAtLowVal + p_SetptAtHighVal)", "0.5 * (p_SetptAtLowVal - p_SetptAtHighVal)")),
    ("F3978", "Interp", "double Lower, double Upper, double InterpFac", "double",
     "return Lower + InterpFac * (Upper - Lower);",
     ("Lower + InterpFac", "Lower - InterpFac"), ("p_Lower + p_InterpFac", "p_Lower - p_InterpFac")),
    ("F5097", "PsyHFnTdbW_fast", "double TDB, double dW", "double",
     "return 1.00484e3 * TDB + dW * (2.50094e6 + 1.85895e3 * TDB);",
     ("1.00484e3 * TDB +", "1.00484e3 * TDB -"), ("1.00484e3 * p_TDB +", "1.00484e3 * p_TDB -")),
    ("F5120", "F7", "double X, double A0, double A1, double A2, double A3, double A4, double A5, double A6", "double",
     "return (A0 + X * (A1 + X * (A2 + X * (A3 + X * (A4 + X * (A5 + X * A6)))))) / 1.0E10;",
     ("(A0 + X", "(A0 - X"), ("(p_A0 + p_X", "(p_A0 - p_X")),
    ("F6340", "InterpolateBetweenFourValues", "double X, double Y, double X1, double X2, double Y1, double Y2, double Fx1y1, double Fx1y2, double Fx2y1, double Fx2y2", "double",
     "Real64 InterpResult;\n InterpResult = (Fx1y1 / ((X2 - X1) * (Y2 - Y1))) * (X2 - X) * (Y2 - Y) + (Fx2y1 / ((X2 - X1) * (Y2 - Y1))) * (X - X1) * (Y2 - Y) +\n"
     " (Fx1y2 / ((X2 - X1) * (Y2 - Y1))) * (X2 - X) * (Y - Y1) + (Fx2y2 / ((X2 - X1) * (Y2 - Y1))) * (X - X1) * (Y - Y1);\n return InterpResult;",
     ("(Y2 - Y) + (Fx2y1", "(Y2 - Y) - (Fx2y1"), ("(p_Y2 - p_Y) + (p_Fx2y1", "(p_Y2 - p_Y) - (p_Fx2y1")),
    ("F6339", "InterpolateBetweenTwoValues", "double X, double X0, double X1, double F0, double F1", "double",
     "Real64 InterpResult;\n InterpResult = F0 + ((X - X0) / (X1 - X0)) * (F1 - F0);\n return InterpResult;",
     ("F0 + ((X", "F0 - ((X"), ("p_F0 + ((p_X", "p_F0 - ((p_X")),
    ("F5119", "F6", "double X, double A0, double A1, double A2, double A3, double A4, double A5", "double",
     "return A0 + X * (A1 + X * (A2 + X * (A3 + X * (A4 + X * A5))));",
     ("A0 + X", "A0 - X"), ("p_A0 + p_X", "p_A0 - p_X")),
    ("F3343", "CalcMitchell", "double WindAtZ, double LengthScale", "double",
     "return 8.6 * std::pow(WindAtZ, 0.6) / std::pow(LengthScale, 0.4);",
     ("0.6) / std", "0.6) - std"), ("0.6) / libm_pow", "0.6) - libm_pow")),
    ("F5460", "neq", "double a, double b", "bool",
     "return std::abs(a - b) > 2.0;",
     ("(a - b)", "(a + b)"), ("(p_a - p_b)", "(p_a + p_b)")),
    ("F3977", "epexp", "double numerator, double denominator", "double",
     "if (denominator == 0.0) {\n return 0.0;\n }\n return std::exp(numerator / denominator);",
     ("numerator / denominator", "numerator - denominator"), ("p_numerator / p_denominator", "p_numerator - p_denominator")),
    ("F5781", "CalcSatVapPressFromTempTorr", "double Temp", "double",
     "return std::exp(18.6686 - 4030.183 / (Temp + 235.0));",
     ("(Temp + 235.0)", "(Temp - 235.0)"), ("(p_Temp + 235.0)", "(p_Temp - 235.0)")),
    ("F3965", "SafeDivide", "double a, double b", "double",
     "Real64 constexpr SMALL(1.E-10);\n if (std::abs(b) >= SMALL) {\n return a / b;\n }\n return a / sign(SMALL, b);",
     ("return a / b;", "return a + b;"), ("return p_a / p_b", "return p_a + p_b")),
]
