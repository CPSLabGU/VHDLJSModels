// ArrangementTests.swift
// LLFSMGenerate
//
// Created by Morgan McColl.
// Copyright © 2024 Morgan McColl. All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions
// are met:
//
// 1. Redistributions of source code must retain the above copyright
//    notice, this list of conditions and the following disclaimer.
//
// 2. Redistributions in binary form must reproduce the above
//    copyright notice, this list of conditions and the following
//    disclaimer in the documentation and/or other materials
//    provided with the distribution.
//
// 3. All advertising materials mentioning features or use of this
//    software must display the following acknowledgement:
//
//    This product includes software developed by Morgan McColl.
//
// 4. Neither the name of the author nor the names of contributors
//    may be used to endorse or promote products derived from this
//    software without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
// "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
// LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
// A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER
// OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
// PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
// PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
// LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
// NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
// SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// -----------------------------------------------------------------------
// This program is free software; you can redistribute it and/or
// modify it under the above terms or under the terms of the GNU
// General Public License as published by the Free Software Foundation;
// either version 2 of the License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program; if not, see http://www.gnu.org/licenses/
// or write to the Free Software Foundation, Inc., 51 Franklin Street,
// Fifth Floor, Boston, MA  02110-1301, USA.

import Foundation
import JavascriptModel
import TestHelpers
import Testing
import VHDLMachines
@testable import VHDLMachineTransformations
import VHDLParsing

// swiftlint:disable type_body_length

/// Test class for `Arrangement` extensions.
@Suite
final class ArrangementTests: TransformationsFileTester {

    /// A model of the arrangement.
    var model = ArrangementModel(
        clocks: [],
        externalVariables: "",
        machines: [],
        globalVariables: "",
        arrangements: []
    )

    /// Initialise the model before every test.
    override init() {
        super.init()
        self.model = ArrangementModel.pingArrangement(path: self.pingMachineDirectory)
    }

    /// Test that the arrangement is created correctly from the model.
    @Test
    func testArrangementCreation() throws {
        #expect(try Arrangement(model: model, arrangement: arrangementURL) == .pingArrangement)
    }

    /// Test the arrangement is still created using relative paths.
    @Test
    func testArrangementCreationWithRelativePath() throws {
        let subdir = self.workspaceDirectory.appendingPathComponent("subdir", isDirectory: true)
        let pingURL = subdir.appendingPathComponent("PingMachine.machine", isDirectory: true)
        try self.manager.createDirectory(at: pingURL, withIntermediateDirectories: true)
        let modelURL = pingURL.appendingPathComponent("model.json", isDirectory: false)
        let data = try encoder.encode(MachineModel.pingMachine)
        try data.write(to: modelURL)
        model.machines[0].path = "subdir/PingMachine.machine"
        #expect(try Arrangement(model: model, arrangement: arrangementURL) == .pingArrangement)
    }

    /// Test that nested arrangement types and machine types are discovered recursively.
    @Test
    func testNestedArrangementCreationAndRecursiveTypeDiscovery() throws {
        let childURL = workspaceDirectory.appendingPathComponent("Child.arrangement", isDirectory: true)
        try write(model: model, to: childURL)
        model.machines = []
        model.arrangements = [
            ArrangementReference(
                name: "Child_inst",
                path: "Child.arrangement",
                mappings: [
                    JavascriptModel.VariableMapping(source: "clk", destination: "clk"),
                    JavascriptModel.VariableMapping(source: "externalPing", destination: "externalPing"),
                    JavascriptModel.VariableMapping(source: "externalPong", destination: "externalPong"),
                ]
            )
        ]
        #expect(try model.machineTypes(basePath: workspaceDirectory).map(\.rawValue) == ["PingMachine"])
        #expect(try model.arrangementTypes(basePath: workspaceDirectory).map(\.rawValue) == ["Child"])
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that invalid and duplicate sub-arrangement references are rejected.
    @Test
    func testInvalidSubArrangementReferences() throws {
        let childModel = model
        model.arrangements = [
            ArrangementReference(name: "Missing_inst", path: "Missing.arrangement", mappings: [])
        ]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        let childURL = workspaceDirectory.appendingPathComponent("Child.arrangement", isDirectory: true)
        try write(model: childModel, to: childURL)
        let reference = ArrangementReference(
            name: "Child_inst",
            path: "Child.arrangement",
            mappings: [
                JavascriptModel.VariableMapping(source: "clk", destination: "clk"),
                JavascriptModel.VariableMapping(source: "externalPing", destination: "externalPing"),
                JavascriptModel.VariableMapping(source: "externalPong", destination: "externalPong"),
            ]
        )
        var invalidName = reference
        invalidName.name = "invalid name!"
        model.arrangements = [invalidName]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model.arrangements = [reference, reference]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        let collidingTypeURL = workspaceDirectory.appendingPathComponent(
            "PingMachine.arrangement",
            isDirectory: true
        )
        try write(model: childModel, to: collidingTypeURL)
        model.arrangements = [
            ArrangementReference(
                name: "Collision_inst",
                path: "PingMachine.arrangement",
                mappings: reference.mappings
            )
        ]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that invalid arrangement paths, names, and required contents are rejected.
    @Test
    func testInvalidArrangementDefinitions() throws {
        let invalidPath = workspaceDirectory.appendingPathComponent(
            "NotAnArrangement.machine",
            isDirectory: true
        )
        try manager.createDirectory(at: invalidPath, withIntermediateDirectories: true)
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: invalidPath) }

        let invalidName = workspaceDirectory.appendingPathComponent(
            "Invalid Name.arrangement",
            isDirectory: true
        )
        try manager.createDirectory(at: invalidName, withIntermediateDirectories: true)
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: invalidName) }
        let oldModel = model
        model.machines = []
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model = oldModel
        model.clocks = []
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model = oldModel
        model.globalVariables += "\nsignal clk: std_logic;"
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that the init returns nil for invalid machine references.
    @Test
    func testInvalidMachineReferences() throws {
        let oldRef = model.machines[0]
        model.machines += [model.machines[0]]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model.machines = [oldRef]
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
        var ref = oldRef
        ref.path = String(ref.path.dropLast(8))
        model.machines = [ref]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model.machines = [oldRef]
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
        var invalidMapping = oldRef
        invalidMapping.mappings[0] = JavascriptModel.VariableMapping(
            source: "invalid name!",
            destination: "clk"
        )
        model.machines = [invalidMapping]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model.machines = [oldRef]
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
        try self.manager.removeItem(
            at: self.pingMachineDirectory.appendingPathComponent("model.json", isDirectory: false)
        )
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that invalid machine instance names and mapping destinations are rejected.
    @Test
    func testInvalidMachineInstanceAndMappingDestination() {
        let oldRef = model.machines[0]
        var invalidMapping = oldRef
        invalidMapping.mappings[0] = JavascriptModel.VariableMapping(
            source: "clk",
            destination: "invalid name!"
        )
        model.machines = [invalidMapping]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        var invalidName = oldRef
        invalidName.name = "invalid name!"
        model.machines = [invalidName]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that the init returns nil for invalid variables.
    @Test
    func testInitReturnsNilForInvalidVariables() {
        let oldModel = model
        model.externalVariables += "\nsignal invalid_data!: in std_logic;"
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model = oldModel
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model.globalVariables += "\nsignal invalid_data!: in std_logic;"
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model = oldModel
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model.clocks += [ClockModel(name: "clk2", frequency: "invalid")]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        model = oldModel
        #expect(throws: Never.self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test the path, instance-name, and type-name checks in the instance conversion.
    @Test
    func testLLFSMInstanceReferenceValidation() {
        #expect(
            throws: (any Error).self
        ) {
            try LLFSMInstance(
                reference: LLFSMReference(name: "Machine_inst", path: "Machine", mappings: [])
            )
        }
        #expect(
            throws: (any Error).self
        ) {
            try LLFSMInstance(
                reference: LLFSMReference(name: "invalid name!", path: "Machine.machine", mappings: [])
            )
        }
        #expect(
            throws: (any Error).self
        ) {
            try LLFSMInstance(
                reference: LLFSMReference(name: "Machine_inst", path: "Invalid Name.machine", mappings: [])
            )
        }
        #expect(
            throws: Never.self
        ) {
            try LLFSMInstance(
                reference: LLFSMReference(name: "Machine_inst", path: "Machine.machine", mappings: [])
            )
        }
    }

    /// Test type discovery rejection paths and empty arrangement discovery.
    @Test
    func testArrangementTypeDiscoveryValidation() throws {
        #expect(try model.arrangementTypes(basePath: workspaceDirectory).isEmpty)
        let missingCurrentPath = workspaceDirectory.appendingPathComponent(
            "Missing.arrangement",
            isDirectory: true
        )
        #expect(
            throws: (any Error).self
        ) {
            try model.arrangementTypes(basePath: workspaceDirectory, currentPath: missingCurrentPath)
        }
        let invalidTypeURL = workspaceDirectory.appendingPathComponent(
            "Invalid Name.arrangement",
            isDirectory: true
        )
        try write(model: model, to: invalidTypeURL)
        model.arrangements = [
            ArrangementReference(name: "Invalid_inst", path: "Invalid Name.arrangement", mappings: [])
        ]
        #expect(throws: (any Error).self) { try model.arrangementTypes(basePath: workspaceDirectory) }
        model.arrangements = [
            ArrangementReference(name: "Missing_inst", path: "Missing.arrangement", mappings: [])
        ]
        #expect(throws: (any Error).self) { try model.arrangementTypes(basePath: workspaceDirectory) }
        let incompleteURL = workspaceDirectory.appendingPathComponent(
            "Incomplete.arrangement",
            isDirectory: true
        )
        try manager.createDirectory(at: incompleteURL, withIntermediateDirectories: true)
        model.arrangements = [
            ArrangementReference(name: "Incomplete_inst", path: "Incomplete.arrangement", mappings: [])
        ]
        #expect(throws: (any Error).self) { try model.arrangementTypes(basePath: workspaceDirectory) }
    }

    /// Test machine type validation for malformed types and nested model files.
    @Test
    func testMachineTypeDiscoveryValidation() throws {
        let invalidTypeURL = workspaceDirectory.appendingPathComponent(
            "Invalid Name.machine",
            isDirectory: true
        )
        try manager.createDirectory(at: invalidTypeURL, withIntermediateDirectories: true)
        model.machines = [
            MachineReference(name: "Invalid_inst", path: "Invalid Name.machine", mappings: [])
        ]
        #expect(throws: (any Error).self) { try model.machineTypes(basePath: workspaceDirectory) }
        let incompleteURL = workspaceDirectory.appendingPathComponent(
            "Incomplete.arrangement",
            isDirectory: true
        )
        try manager.createDirectory(at: incompleteURL, withIntermediateDirectories: true)
        model.machines = []
        model.arrangements = [
            ArrangementReference(name: "Incomplete_inst", path: "Incomplete.arrangement", mappings: [])
        ]
        #expect(throws: (any Error).self) { try model.machineTypes(basePath: workspaceDirectory) }
    }

    /// Test that mappings with valid names must still target the referenced interface.
    @Test
    func testMappingsMustTargetReferencedInterfaces() throws {
        let childModel = model
        var invalidMachineMapping = model.machines[0]
        invalidMachineMapping.mappings = [
            JavascriptModel.VariableMapping(source: "clk", destination: "not_a_port")
        ]
        model.machines = [invalidMachineMapping]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
        let childURL = workspaceDirectory.appendingPathComponent("Child.arrangement", isDirectory: true)
        try write(model: childModel, to: childURL)
        model.machines = []
        model.arrangements = [
            ArrangementReference(
                name: "Child_inst",
                path: "Child.arrangement",
                mappings: [JavascriptModel.VariableMapping(source: "clk", destination: "not_a_port")]
            )
        ]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that nested arrangement types cannot reuse the containing arrangement's type.
    @Test
    func testNestedArrangementCannotReuseContainingType() throws {
        let childURL = workspaceDirectory.appendingPathComponent("PingPong.arrangement", isDirectory: true)
        try write(model: model, to: childURL)
        model.machines = []
        model.arrangements = [
            ArrangementReference(
                name: "Nested_inst",
                path: "PingPong.arrangement",
                mappings: [
                    JavascriptModel.VariableMapping(source: "clk", destination: "clk"),
                    JavascriptModel.VariableMapping(source: "externalPing", destination: "externalPing"),
                    JavascriptModel.VariableMapping(source: "externalPong", destination: "externalPong"),
                ]
            )
        ]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that a nested machine cannot reuse the containing arrangement's type.
    @Test
    func testNestedMachineCannotReuseContainingType() throws {
        let collidingMachineURL = workspaceDirectory.appendingPathComponent(
            "PingPong.machine",
            isDirectory: true
        )
        try manager.createDirectory(at: collidingMachineURL, withIntermediateDirectories: true)
        model.machines = [
            MachineReference(name: "Collision_inst", path: "PingPong.machine", mappings: [])
        ]
        #expect(throws: (any Error).self) { try Arrangement(model: model, arrangement: arrangementURL) }
    }

    /// Test that resource validation checks existence, directory status, and suffix.
    @Test
    func testEntityValidation() throws {
        #expect(pingMachineDirectory.isValidEntity(suffix: ".machine"))
        #expect(!pingMachineDirectory.isValidEntity(suffix: ".arrangement"))
        let fileURL = workspaceDirectory.appendingPathComponent(
            "NotADirectory.arrangement",
            isDirectory: false
        )
        try Data().write(to: fileURL)
        #expect(!fileURL.isValidEntity(suffix: ".arrangement"))
        let missingURL = workspaceDirectory.appendingPathComponent("Missing.arrangement", isDirectory: true)
        #expect(!missingURL.isValidEntity(suffix: ".arrangement"))
    }

    /// Write the model to the url.
    private func write(model: ArrangementModel, to url: URL) throws {
        try manager.createDirectory(at: url, withIntermediateDirectories: true)
        let modelURL = url.appendingPathComponent("model.json", isDirectory: false)
        try encoder.encode(model).write(to: modelURL)
    }

}

// swiftlint:enable type_body_length
