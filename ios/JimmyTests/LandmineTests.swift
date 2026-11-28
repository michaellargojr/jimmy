import Foundation
import Testing
@testable import Jimmy

// Landmine (Nov 28, 2026): its own equipment family, the Landmine Press base, and landmine
// variations offered on the bases people load one (rows, squats, lunges, RDLs, rotations).

@Suite struct LandmineTests {
    private func freshStore() -> AppStore {
        let store = AppStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("landmine-test-\(uid()).json"))
        store.resetToSeed()
        return store
    }

    @Test func landmineIsItsOwnFamily() throws {
        #expect(EquipmentFamily.landmine.equipment == .landmine)
        #expect(Equipment.landmine.family == .landmine)
        #expect(EquipmentFamily.landmine.label == "Landmine")
        // Saved data keeps the plain word, and reads back.
        let json = #"{"id":"v1","exerciseId":"e1","name":"x","equipment":"landmine","arms":"one","repMin":5,"repMax":8,"defaultWarmup":true,"defaultSets":2}"#
        let v = try JSONDecoder().decode(Version.self, from: Data(json.utf8))
        #expect(v.family == .landmine && v.arms == .one)
        #expect(!v.isBarbell)                                   // no EZ or straight bar choice on a set
    }

    @Test func parsesAndLabelsLandmineVariations() {
        let s = VariationSpec("landmine one half-kneeling")
        #expect(s?.family == .landmine && s?.arms == .one && s?.position == .halfKneeling && s?.tag == nil)
        #expect(variationLabel(family: .landmine, arms: .one, position: .standing, tag: nil, legs: false) == "Landmine · one arm · standing")
        #expect(variationLabel(family: .landmine, arms: .two, position: nil, tag: nil, legs: true) == "Landmine")
    }

    @Test func libraryHasLandminePressAndLandmineVariations() throws {
        let press = try #require(libraryBase(named: "Landmine Press"))
        #expect(press.group == .Shoulders)
        #expect(press.primary == ["front delt"])
        #expect(press.secondary == ["upper chest", "triceps"])
        #expect(press.variations.allSatisfy { $0.family == .landmine })
        #expect(press.variations.first.map { variationLabel($0, legs: false) } == "Landmine · one arm · standing")
        for name in ["Row", "Squat", "Split Squat", "Lunge", "Romanian Deadlift", "Woodchop"] {
            #expect(libraryBase(named: name)?.variations.contains { $0.family == .landmine } == true, "\(name)")
        }
        // The new name doesn't land on another base.
        #expect(libraryBase(named: "Shoulder Press")?.aliases.contains("Landmine Press") == false)
    }

    @Test func existingDataGetsTheNewBaseOnce() throws {
        let store = freshStore()
        // Data made before Landmine Press: drop the base and the aliases added with it.
        store.exercises.removeAll { $0.name == "Landmine Press" }
        let rowIndex = try #require(store.exercises.firstIndex { $0.name == "Row" })
        store.exercises[rowIndex].aliases.removeAll { $0.hasPrefix("Landmine") || $0.hasPrefix("Meadows") }
        let before = store.versions
        let workouts = store.workouts
        let routines = store.routines

        #expect(store.fillLibrary())
        let press = try #require(store.base(named: "Landmine Press"))
        #expect(press.muscleGroup == .Shoulders && press.custom != true)
        #expect(store.base(named: "Row")?.aliases.contains("Landmine Row") == true)
        #expect(store.exercises.count == LIBRARY.count)
        // Nothing you logged or built moves.
        #expect(store.versions == before)
        #expect(store.workouts == workouts)
        #expect(store.routines == routines)
        // A second launch has nothing to add.
        #expect(!store.fillLibrary())
    }

    @Test func workoutTitlesNameTheLandmineOnce() throws {
        let store = freshStore()
        let press = try #require(store.base(named: "Landmine Press"))
        let v = store.makeVariation(base: press, spec: VariationSpec(family: .landmine, arms: .one, position: .halfKneeling))
        #expect(store.workoutName(v) == "Landmine Press")
        #expect(store.variationText(v) == "Landmine · one arm · half kneeling")
        let row = try #require(store.base(named: "Row"))
        let r = store.makeVariation(base: row, spec: VariationSpec(family: .landmine, position: .bentOver))
        #expect(store.workoutName(r) == "Landmine Row")
        // Other titles are unchanged.
        let sp = try #require(store.base(named: "Shoulder Press"))
        let d = store.makeVariation(base: sp, spec: VariationSpec(family: .dumbbell, position: .seated))
        #expect(store.workoutName(d) == "Dumbbell Shoulder Press")
    }
}
