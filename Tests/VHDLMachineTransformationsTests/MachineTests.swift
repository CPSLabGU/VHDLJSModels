// MachineTests.swift
// VHDLMachineTransformations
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
//

import JavascriptModel
import Testing
import VHDLMachines
@testable import VHDLMachineTransformations
import VHDLParsing

/// Test class for `Machine` extensions.
@Suite
struct MachineTests {

    /// The default states in the machine under test.
    let states = [
        StateModel(
            name: "state1",
            variables: "signal s1_x: std_logic;",
            externalVariables: "y",
            actions: [
                ActionModel(name: "OnExit", code: "y <= s1_x;")
            ],
            layout: StateLayout(position: Point2D(x: 0, y: 0), dimensions: Point2D(x: 1, y: 1))
        ),
        StateModel(
            name: "state2",
            variables: "signal s2_x: std_logic;",
            externalVariables: "",
            actions: [
                ActionModel(name: "OnEntry", code: "s2_x <= '0';")
            ],
            layout: StateLayout(position: Point2D(x: 2, y: 2), dimensions: Point2D(x: 3, y: 3))
        ),
    ]

    /// The default transitions in this machine.
    let transitions = [
        TransitionModel(
            source: "state1",
            target: "state2",
            condition: "true",
            layout: TransitionLayout(
                path: BezierPath(
                    source: Point2D(x: 1, y: 1),
                    target: Point2D(x: 2, y: 2),
                    control0: Point2D(x: 1, y: 2),
                    control1: Point2D(x: 2, y: 1)
                )
            )
        )
    ]

    /// The clocks in the machine.
    let clocks = [
        ClockModel(name: "clk", frequency: "100 MHz")
    ]

    /// The model under test.
    var model: MachineModel

    // swiftlint:disable force_unwrapping

    /// The expected machine.
    var expected: Machine

    // swiftlint:disable function_body_length

    /// Initialise the test properties before each test.
    init() {
        self.model = MachineModel(
            states: states,
            externalVariables: "y: out std_logic;",
            machineVariables: "signal x: std_logic;",
            includes: "library IEEE;\nuse std_logic_1164.all;",
            transitions: transitions,
            initialState: "state1",
            suspendedState: "state2",
            clocks: clocks
        )
        self.expected = Machine(
            actions: [
                VariableName(rawValue: "Internal")!,
                VariableName(rawValue: "OnEntry")!,
                VariableName(rawValue: "OnExit")!,
            ],
            includes: [
                .library(value: VariableName(rawValue: "IEEE")!),
                .include(statement: UseStatement(rawValue: "use std_logic_1164.all;")!),
            ],
            externalSignals: [PortSignal(type: .stdLogic, name: VariableName(rawValue: "y")!, mode: .output)],
            clocks: [Clock(name: VariableName(rawValue: "clk")!, frequency: 100, unit: .MHz)],
            drivingClock: 0,
            machineSignals: [LocalSignal(type: .stdLogic, name: VariableName(rawValue: "x")!)],
            isParameterised: false,
            parameterSignals: [],
            returnableSignals: [],
            states: [
                State(
                    name: VariableName(rawValue: "state1")!,
                    actions: [
                        VariableName(rawValue: "OnExit")!: .statement(
                            statement: .assignment(
                                name: .variable(reference: .variable(name: VariableName(rawValue: "y")!)),
                                value: .reference(
                                    variable: .variable(
                                        reference: .variable(name: VariableName(rawValue: "s1_x")!)
                                    )
                                )
                            )
                        )
                    ],
                    signals: [LocalSignal(type: .stdLogic, name: VariableName(rawValue: "s1_x")!)],
                    externalVariables: [VariableName(rawValue: "y")!]
                ),
                State(
                    name: VariableName(rawValue: "state2")!,
                    actions: [
                        VariableName(rawValue: "OnEntry")!: .statement(
                            statement: .assignment(
                                name: .variable(reference: .variable(name: VariableName(rawValue: "s2_x")!)),
                                value: .literal(value: .bit(value: .low))
                            )
                        )
                    ],
                    signals: [LocalSignal(type: .stdLogic, name: VariableName(rawValue: "s2_x")!)],
                    externalVariables: []
                ),
            ],
            transitions: [
                Transition(condition: .conditional(condition: .literal(value: true)), source: 0, target: 1)
            ],
            initialState: 0,
            suspendedState: 1
        )
    }

    // swiftlint:enable function_body_length

    // swiftlint:enable force_unwrapping

    /// Test the model is converted correctly.
    @Test
    func testConversionInit() throws {
        #expect(try Machine(model: model) == expected)
    }

    /// Test for incorrect actions.
    @Test
    mutating func testInvalidActions() throws {
        model.states[0].actions = [ActionModel(name: "1 2 3", code: "null;")]
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.states[0].actions = [ActionModel(name: "OnExit", code: "invalid code")]
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
    }

    /// Test for invalid includes.
    @Test
    mutating func testInvalidIncludes() throws {
        model.includes += "\ninvalid code;"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.includes = "This is invalid"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.includes = ""
        expected.includes = []
        #expect(try Machine(model: model) == expected)
    }

    /// Test for invalid machine variables.
    @Test
    mutating func testInvalidMachineVariables() throws {
        model.machineVariables += "\ninvalid code;"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.machineVariables = "This is invalid"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.machineVariables = ""
        expected.machineSignals = []
        #expect(try Machine(model: model) == expected)
    }

    /// Test invalid external variables are detected.
    @Test
    mutating func testInvalidExternals() throws {
        model.externalVariables += "\ninvalid code;"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.externalVariables = "This is invalid"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.externalVariables = ""
        expected.externalSignals = []
        #expect(try Machine(model: model) == expected)
    }

    /// Test invalid clocks are detected.
    @Test
    mutating func testInvalidClocks() {
        model.clocks += [ClockModel(name: "invalid name", frequency: "100 Hz")]
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.clocks = [ClockModel(name: "clk", frequency: "Invalid freq")]
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.clocks = []
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
    }

    /// Test for invalid transitions.
    @Test
    mutating func testInvalidTransitions() throws {
        model.transitions += [
            TransitionModel(
                source: "state2",
                target: "state1",
                condition: "invalid condition",
                layout: TransitionLayout(
                    path: BezierPath(
                        source: Point2D(x: 2, y: 2),
                        target: Point2D(x: 2, y: 1),
                        control0: Point2D(x: 1, y: 2),
                        control1: Point2D(x: 1, y: 1)
                    )
                )
            )
        ]
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.transitions = transitions
        model.transitions[0].source = "invalidState"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.transitions = []
        expected.transitions = []
        #expect(try Machine(model: model) == expected)
    }

    /// Test for invalid initial and suspended states.
    @Test
    mutating func testInvalidInitialSuspended() {
        var invalidInitial = model
        invalidInitial.states[0].name = "NotInitialState"
        #expect(throws: (any Error).self) {
            try Machine(model: invalidInitial)
        }
        invalidInitial.initialState = ""
        #expect(throws: (any Error).self) {
            try Machine(model: invalidInitial)
        }
        invalidInitial.initialState = "state3"
        #expect(throws: (any Error).self) {
            try Machine(model: invalidInitial)
        }
        var invalidSuspended = model
        invalidSuspended.states[0].name = "NotSuspendedState"
        #expect(throws: (any Error).self) {
            try Machine(model: invalidSuspended)
        }
        invalidSuspended.suspendedState = ""
        #expect(throws: (any Error).self) {
            try Machine(model: invalidSuspended)
        }
        invalidSuspended.suspendedState = "state3"
        #expect(throws: (any Error).self) {
            try Machine(model: invalidSuspended)
        }
        model.suspendedState = nil
        #expect(throws: Never.self) { try Machine(model: model) }
        model.suspendedState = "state3"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
    }

    /// Test for unique names.
    @Test
    mutating func testUniqueNames() {
        model.clocks[0].name = "OnEntry"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.clocks[0].name = "x"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.clocks[0].name = "y"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.clocks[0].name = "s1_x"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
        model.clocks[0].name = "state1"
        #expect(throws: (any Error).self) {
            try Machine(model: model)
        }
    }

}
