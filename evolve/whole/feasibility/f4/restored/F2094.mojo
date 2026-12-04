def ShiftTemperaturesForNewIteration(mut self) raises:
        for X in range(Int(self.x_max_index) + 1):
            for Y in range(Int(self.y_max_index) + 1):
                for Z in range(Int(self.z_max_index) + 1):
                    ref cell = self.Cells[X, Y, Z]
    
                    cell.Temperature_PrevIteration = cell.Temperature
    
                    if cell.cellType == PlantPipingSystemsManager__CellType.Pipe:
    
                        for ref radCell in cell.PipeCellData.Soil:
                            radCell.Temperature_PrevIteration = radCell.Temperature
    
                        cell.PipeCellData.Fluid.Temperature_PrevIteration = cell.PipeCellData.Fluid.Temperature
    
                        cell.PipeCellData.Pipe.Temperature_PrevIteration = cell.PipeCellData.Pipe.Temperature
    
                        cell.PipeCellData.Insulation.Temperature_PrevIteration = cell.PipeCellData.Insulation.Temperature
# from F2093
