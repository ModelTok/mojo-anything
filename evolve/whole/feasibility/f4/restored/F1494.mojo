def InitializeReturnAirTemperatureConstraints(mut self, var p_min_: Float64, var p_max_: Float64, var p_minBlank: Bool, var p_maxBlank: Bool) raises:
        self.Minimum_Return_Air_Temperature = p_min_
        self.Maximum_Return_Air_Temperature = p_max_
        self.Minimum_Return_Air_Temperature_Blank = p_minBlank
        self.Maximum_Return_Air_Temperature_Blank = p_maxBlank
# from F1491
