//
//  CustomFoodsView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI

struct CustomFoodsView: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var showingAddFood = false
    @State private var selectedFood: CustomFood?
    @State private var foodToEdit: CustomFood?
    @State private var showingDeleteAlert = false
    @State private var foodToDelete: CustomFood?
    
    var body: some View {
        NavigationStack {
            VStack {
                if nutritionData.customFoods.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "fork.knife")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No custom foods yet")
                            .font(.title3)
                            .foregroundColor(.secondary)
                        Text("Tap the + button to add your first custom food")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    List {
                        ForEach(nutritionData.customFoods) { food in
                            Button {
                                selectedFood = food
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(food.name)
                                            .font(.headline)
                                            .foregroundColor(.primary)
                                        
                                        HStack(spacing: 12) {
                                            Label("\(Int(food.calories))", systemImage: "flame.fill")
                                                .font(.caption)
                                                .foregroundColor(.orange)
                                            Label("\(Int(food.protein))g", systemImage: "p.circle.fill")
                                                .font(.caption)
                                                .foregroundColor(.green)
                                            Label("\(Int(food.carbs))g", systemImage: "c.circle.fill")
                                                .font(.caption)
                                                .foregroundColor(.blue)
                                            Label("\(Int(food.fat))g", systemImage: "f.circle.fill")
                                                .font(.caption)
                                                .foregroundColor(.yellow)
                                        }
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.gray)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Custom Foods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingAddFood = true
                    }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddFood) {
                AddCustomFoodView(nutritionData: nutritionData)
            }
            .sheet(item: $selectedFood) { food in
                CustomFoodDetailView(
                    food: food,
                    nutritionData: nutritionData,
                    onEdit: {
                        foodToEdit = food
                    },
                    onDelete: {
                        foodToDelete = food
                        showingDeleteAlert = true
                    }
                )
            }
            .sheet(item: $foodToEdit) { food in
                EditCustomFoodView(food: food, nutritionData: nutritionData)
            }
            .alert("Delete Custom Food?", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) {
                    foodToDelete = nil
                }
                Button("Delete", role: .destructive) {
                    if let food = foodToDelete {
                        nutritionData.deleteCustomFood(food)
                        selectedFood = nil
                        foodToDelete = nil
                    }
                }
            } message: {
                if let food = foodToDelete {
                    Text("Are you sure you want to delete '\(food.name)'? This action cannot be undone.")
                }
            }
        }
    }
}

// Add Custom Food View
struct AddCustomFoodView: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    
    @State private var name: String = ""
    @State private var calories: String = ""
    @State private var protein: String = ""
    @State private var carbs: String = ""
    @State private var fat: String = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, calories, protein, carbs, fat
    }
    
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        Double(calories) != nil &&
        Double(protein) != nil &&
        Double(carbs) != nil &&
        Double(fat) != nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Food Information")) {
                    TextField("Food Name", text: $name)
                        .focused($focusedField, equals: .name)
                }
                
                Section(header: Text("Nutrition (per serving)")) {
                    HStack {
                        Image(systemName: "flame.fill")
                            .foregroundColor(.orange)
                        TextField("Calories", text: $calories)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .calories)
                        Text("kcal")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "p.circle.fill")
                            .foregroundColor(.green)
                        TextField("Protein", text: $protein)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .protein)
                        Text("g")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "c.circle.fill")
                            .foregroundColor(.blue)
                        TextField("Carbs", text: $carbs)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .carbs)
                        Text("g")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "f.circle.fill")
                            .foregroundColor(.yellow)
                        TextField("Fat", text: $fat)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .fat)
                        Text("g")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Add Custom Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveFood()
                    }
                    .disabled(!isValid)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
        }
    }
    
    private func saveFood() {
        guard let caloriesValue = Double(calories),
              let proteinValue = Double(protein),
              let carbsValue = Double(carbs),
              let fatValue = Double(fat) else { return }
        
        let customFood = CustomFood(
            name: name.trimmingCharacters(in: .whitespaces),
            calories: caloriesValue,
            protein: proteinValue,
            carbs: carbsValue,
            fat: fatValue
        )
        
        nutritionData.addCustomFood(customFood)
        dismiss()
    }
}

// Custom Food Detail View
struct CustomFoodDetailView: View {
    let food: CustomFood
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    var onEdit: () -> Void
    var onDelete: () -> Void
    
    @State private var servingAmount: Double = 1.0
    @State private var showingLoggedAlert = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Food Name
                    Text(food.name)
                        .font(.title)
                        .bold()
                    
                    // Nutrition Summary
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Nutrition (per serving)")
                            .font(.headline)
                        
                        HStack(spacing: 16) {
                            NutritionBadge(label: "Cal", value: food.calories, color: .orange)
                            NutritionBadge(label: "Protein", value: food.protein, unit: "g", color: .green)
                            NutritionBadge(label: "Carbs", value: food.carbs, unit: "g", color: .blue)
                            NutritionBadge(label: "Fat", value: food.fat, unit: "g", color: .yellow)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Serving selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How many servings?")
                            .font(.headline)
                        
                        Text("\(servingAmount, specifier: "%.1f") servings")
                            .font(.title2)
                            .bold()
                        
                        Slider(
                            value: $servingAmount,
                            in: 0.5...10,
                            step: 0.5
                        )
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        Button(action: {
                            logFood()
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Add to Tracker")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                        
                        HStack(spacing: 12) {
                            Button(action: {
                                dismiss()
                                onEdit()
                            }) {
                                HStack {
                                    Image(systemName: "pencil")
                                    Text("Edit")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.orange)
                                .cornerRadius(10)
                            }
                            
                            Button(action: {
                                dismiss()
                                onDelete()
                            }) {
                                HStack {
                                    Image(systemName: "trash")
                                    Text("Delete")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .cornerRadius(10)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Custom Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Added to Tracker", isPresented: $showingLoggedAlert) {
                Button("OK", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("Nutrition values have been added to your daily tracker.")
            }
        }
    }
    
    private func logFood() {
        nutritionData.calories += food.calories * servingAmount
        nutritionData.protein += food.protein * servingAmount
        nutritionData.carbohydrates += food.carbs * servingAmount
        nutritionData.fat += food.fat * servingAmount
        
        // Add to history
        nutritionData.addToHistory(food: food.toFood())
        
        showingLoggedAlert = true
    }
}

// Edit Custom Food View
struct EditCustomFoodView: View {
    let food: CustomFood
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    
    @State private var name: String
    @State private var calories: String
    @State private var protein: String
    @State private var carbs: String
    @State private var fat: String
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, calories, protein, carbs, fat
    }
    
    init(food: CustomFood, nutritionData: NutritionData) {
        self.food = food
        self.nutritionData = nutritionData
        _name = State(initialValue: food.name)
        _calories = State(initialValue: String(food.calories))
        _protein = State(initialValue: String(food.protein))
        _carbs = State(initialValue: String(food.carbs))
        _fat = State(initialValue: String(food.fat))
    }
    
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        Double(calories) != nil &&
        Double(protein) != nil &&
        Double(carbs) != nil &&
        Double(fat) != nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Food Information")) {
                    TextField("Food Name", text: $name)
                        .focused($focusedField, equals: .name)
                }
                
                Section(header: Text("Nutrition (per serving)")) {
                    HStack {
                        Image(systemName: "flame.fill")
                            .foregroundColor(.orange)
                        TextField("Calories", text: $calories)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .calories)
                        Text("kcal")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "p.circle.fill")
                            .foregroundColor(.green)
                        TextField("Protein", text: $protein)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .protein)
                        Text("g")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "c.circle.fill")
                            .foregroundColor(.blue)
                        TextField("Carbs", text: $carbs)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .carbs)
                        Text("g")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "f.circle.fill")
                            .foregroundColor(.yellow)
                        TextField("Fat", text: $fat)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .fat)
                        Text("g")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Edit Custom Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(!isValid)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
        }
    }
    
    private func saveChanges() {
        guard let caloriesValue = Double(calories),
              let proteinValue = Double(protein),
              let carbsValue = Double(carbs),
              let fatValue = Double(fat) else { return }
        
        let updatedFood = CustomFood(
            id: food.id,
            name: name.trimmingCharacters(in: .whitespaces),
            calories: caloriesValue,
            protein: proteinValue,
            carbs: carbsValue,
            fat: fatValue,
            createdDate: food.createdDate
        )
        
        nutritionData.updateCustomFood(updatedFood)
        dismiss()
    }
}
