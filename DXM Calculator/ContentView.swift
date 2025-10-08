//
//  ContentView.swift
//  DXM Calculator
//
//  Created by Jack Mangano on 3/22/25.
//

import SwiftUI
import SwiftData
import Charts

struct DXMProduct: Identifiable {
    let id = UUID()
    let value: Double
    let name: String
    let type: String
}

struct ContentView: View {
    
    let id = UUID()
    let value: Double   // mg of DXM hBr or mg of Pure per 1 mL (or per 1 “unit” in the original HTML)
    let name: String
    let type: String    // e.g. "HBr" or "Pure"

    var body: some View {
        // Provide any SwiftUI content you want here. For example:
        DXMCalculatorView()
    }
}

struct DXMCalculatorView: View {
    // MARK: - Original data from dxmcalc.html
    private let dxmProducts: [DXMProduct] = [
        DXMProduct(value: 10,      name: "RoboCough (ml)",             type: "HBr"),
        DXMProduct(value: 88.5,    name: "Robitussin DX (oz)",          type: "HBr"),
        DXMProduct(value: 3,       name: "Robitussin DX (ml)",          type: "HBr"),
        DXMProduct(value: 15,      name: "Robitussin Gelcaps (15 mg)",  type: "HBr"),
        DXMProduct(value: 1,       name: "Pure (mg)",                   type: "Pure"),
        DXMProduct(value: 30,      name: "30mg Gelcaps (30 mg caps)",   type: "HBr"),
        DXMProduct(value: 40.9322, name: "RoboTablets (30 mg tablets)", type: "Pure"),
    ]
    
    // MARK: - Auto mode states
    @State private var autoSelectedIndex: Int = 0            // Which product is selected
    @State private var weightAutoInput: String = ""          // Weight text (user input)
    @State private var autoWeightUnit: WeightUnit = .lbs      // "kg" or "lbs"
    
    // MARK: - Plateau results
    // Holds each plateau’s minimum and maximum dosage results
    @State private var plateauValues: [PlateauResult] = PlateauResult.emptyList
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("User Input")) {
                    HStack {
                        Text("Weight:")
                        TextField("Enter weight", text: $weightAutoInput)
                            .keyboardType(.decimalPad)
                    }
                    
                    Picker("Unit", selection: $autoWeightUnit) {
                        Text("kg").tag(WeightUnit.kg)
                        Text("lbs").tag(WeightUnit.lbs)
                    }
                    
                    Picker("Product", selection: $autoSelectedIndex) {
                        ForEach(dxmProducts.indices, id: \.self) { (idx: Int) in
                            Text(dxmProducts[idx].name)
                                .tag(idx)
                        }
                    }
                    .onChange(of: autoSelectedIndex) {
                        recalculate()
                    }
                    
                    Button("Calculate") {
                        recalculate()
                    }
                }
                
                // MARK: - Display Plateau Results
                Section(header: Text("Plateau Ranges")) {
                    ForEach(plateauValues) { result in
                        HStack {
                            Text("\(result.plateau) Plateau:")
                            Spacer()
                            Text("Min: \(result.minString)")
                            Spacer()
                            Text("Max: \(result.maxString)")
                        }
                    }

                    // Show the chart below the list
                    PlateauChartView(plateaus: plateauValues)
                }
            }
            .navigationTitle("DXM Calculator")
            .formStyle(.grouped)
            .padding()
        }
        .onAppear {
            // Initial calculation
            recalculate()
        }
    }
    
    // MARK: - Recalculate all plateau values
    func recalculate() {
        // Attempt to parse user’s weight
        let userWeight: Double = Double(weightAutoInput) ?? 0
        
        guard userWeight > 0 else {
            // Clear results if weight is invalid
            plateauValues = PlateauResult.emptyList
            return
        }
        
        // Convert user weight to kilograms if needed
        let weightInKg = autoWeightUnit == .kg ? userWeight : userWeight * 0.4536
        
        // Calculate mg of DXM per kg, using the user’s chosen approach
        let mgPerKg = calculateAutoMode(weightInKg: weightInKg)
        
        // Now fill in the results for each plateau
        let factor: [Double] = [1.5, 2.5, 2.5, 7.5, 7.5, 15, 15, 20]
        
        // Make sure mgPerKg > 0
        let newPlateaus = stride(from: 0, to: factor.count, by: 2).enumerated().map { (index, offset) -> PlateauResult in
            let pMin = mgPerKg * factor[offset]
            let pMax = mgPerKg * factor[offset + 1]
            
            return PlateauResult(
                plateau: "\(index + 1)",
                minValue: pMin,
                maxValue: pMax
            )
        }
        
        plateauValues = newPlateaus
    }
    
    // MARK: - Auto Mode Calculation
    func calculateAutoMode(weightInKg: Double) -> Double {
        let product = dxmProducts[autoSelectedIndex]
        let autoValue = product.value
        
        let result = weightInKg / autoValue
        return result > 0 ? result : 0
    }
}

// MARK: - Helpers

/// Represents the user’s chosen weight unit.
enum WeightUnit {
    case kg
    case lbs
}

/// Holds the results for a single plateau row (min and max).
struct PlateauResult: Identifiable {
    let id = UUID()
    let plateau: String
    let minValue: Double
    let maxValue: Double
    
    var minString: String {
        // Limit to 2 decimal places
        String(format: "%.2f", minValue)
    }
    
    var maxString: String {
        String(format: "%.2f", maxValue)
    }
    
    static var emptyList: [PlateauResult] = []
}

/// Preview for SwiftUI Canvas
struct DXMCalculatorView_Previews: PreviewProvider {
    static var previews: some View {
        DXMCalculatorView()
    }
}
struct PlateauChartView: View {
    let plateaus: [PlateauResult]
    
    var body: some View {
        Chart(plateaus) { plateau in
            // Filled area spanning from .minValue to .maxValue
            AreaMark(
                x: .value("Plateau", plateauIndex(from: plateau.plateau)),
                yStart: .value("Minimum", plateau.minValue),
                yEnd: .value("Maximum", plateau.maxValue)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(.blue.opacity(0.5))
            
            // Optional line on top of the filled region
            LineMark(
                x: .value("Plateau", plateauIndex(from: plateau.plateau)),
                y: .value("Value", plateau.maxValue)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(.blue)
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        // Adjust the size/layout as desired
        .frame(height: 300)
        .padding()
    }
    
    /// Converts a plateau’s string-based label (e.g. "1") into an integer for the x-axis.
    private func plateauIndex(from plateauString: String) -> Int {
        Int(plateauString) ?? 0
    }
}
