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

/// Test class for `Arrangement` extensions.
@Suite(.serialized)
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
        #expect(try Arrangement(model: model, basePath: machinesDirectory) == .pingArrangement)
    }

    /// Test the arrangement is still created using relative paths.
    @Test
    func testArrangementCreationWithRelativePath() throws {
        let subdir = self.machinesDirectory.appendingPathComponent("subdir", isDirectory: true)
        let pingURL = subdir.appendingPathComponent("PingMachine.machine", isDirectory: true)
        try self.manager.createDirectory(at: pingURL, withIntermediateDirectories: true)
        let modelURL = pingURL.appendingPathComponent("model.json", isDirectory: false)
        let data = try encoder.encode(MachineModel.pingMachine)
        try data.write(to: modelURL)
        model.machines[0].path = "subdir/PingMachine.machine"
        #expect(try Arrangement(model: model, basePath: machinesDirectory) == .pingArrangement)
    }

    /// Test that the init returns nil for invalid machine references.
    @Test
    func testInvalidMachineReferences() throws {
        let oldRef = model.machines[0]
        model.machines += [model.machines[0]]
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model.machines = [oldRef]
        #expect(throws: Never.self) { try Arrangement(model: model, basePath: machinesDirectory) }
        var ref = oldRef
        ref.path = String(ref.path.dropLast(8))
        model.machines = [ref]
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model.machines = [oldRef]
        #expect(throws: Never.self) { try Arrangement(model: model, basePath: machinesDirectory) }
        var invalidMapping = oldRef
        invalidMapping.mappings[0] = JavascriptModel.VariableMapping(
            source: "invalid name!",
            destination: "clk"
        )
        model.machines = [invalidMapping]
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model.machines = [oldRef]
        #expect(throws: Never.self) { try Arrangement(model: model, basePath: machinesDirectory) }
        try self.manager.removeItem(
            at: self.pingMachineDirectory.appendingPathComponent("model.json", isDirectory: false)
        )
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
    }

    /// Test that the init returns nil for invalid variables.
    @Test
    func testInitReturnsNilForInvalidVariables() {
        let oldModel = model
        model.externalVariables += "\nsignal invalid_data!: in std_logic;"
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model = oldModel
        #expect(throws: Never.self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model.globalVariables += "\nsignal invalid_data!: in std_logic;"
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model = oldModel
        #expect(throws: Never.self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model.clocks += [ClockModel(name: "clk2", frequency: "invalid")]
        #expect(throws: (any Error).self) { try Arrangement(model: model, basePath: machinesDirectory) }
        model = oldModel
        #expect(throws: Never.self) { try Arrangement(model: model, basePath: machinesDirectory) }
    }

}
