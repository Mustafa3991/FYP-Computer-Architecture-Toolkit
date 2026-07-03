using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using Microsoft.Data.SqlClient;
using ComputerArchitectureAPI.Models;
using System.Web.Http.Results;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Linq;


namespace ComputerArchitectureAPI.Data.Services
{
    public class ExecutionService
    {

        private const int CARRY_INDEX = 0;
        private const int OVERFLOW_INDEX = 1;
        private const int SIGN_INDEX = 2;
        private const int ZERO_INDEX = 3;


        private int stackPointer = 0;

        public int[] Registers;
        public int[,] Memory;
        public int[] Stack;
        public bool[] Flags;

        private List<Instruction> Instructions;
        private int currentStep;
        private int architectureId;
        private List<Register> ArchitectureRegisters;

        public ExecutionService(int architectureId, int memoryRows, int memoryColumns,
                                int stackSize, List<Register> architectureRegisters, List<Instruction> instructions = null)
        {
            this.architectureId = architectureId;
            ArchitectureRegisters = architectureRegisters;

            Registers = new int[architectureRegisters.Count];
            Memory = new int[memoryRows, memoryColumns];
            Stack = new int[stackSize];
            Flags = new bool[4];

            stackPointer = 0;

            Instructions = instructions ?? new List<Instruction>();
            currentStep = 0;
        }

        public class InstructionExecutionResult
        {
            public bool Success { get; set; }
            public string ErrorMessage { get; set; }
            public string LastOutput { get; set; }
        }

        private class OperandResult
        {
            public bool Success;
            public string Message;
            public int Value;
        }


        public class ExecutionResult
        {
            public bool Success;
            public List<string> Errors = new List<string>();
            public int[] Registers;
            public int[,] Memory;
            public int[] Stack;
            public bool[] Flags;
            public int StackPointer { get; set; }

            // Back to the Dictionary!
            public Dictionary<int, int> MemorySummary = new Dictionary<int, int>();
            public Dictionary<int, int> StackSummary = new Dictionary<int, int>();
            public List<InstructionMapping> InstructionDetails { get; set; } = new List<InstructionMapping>();
        }

        public class InstructionMapping
        {
            public int LineNumber { get; set; }
            public string AssemblyCode { get; set; }
            public string BinaryFormat { get; set; }
        }

        

        // ------------------- EXECUTE PROGRAM -------------------
        public ExecutionResult ExecuteProgram(List<string> userCode, List<Instruction> architectureInstructions, List<Register> architectureRegisters, List<AddressingModes> architectureModes)
        {
            // --- 1. ADD NULL CHECKS HERE (The Guard Clauses) ---
            if (userCode == null) userCode = new List<string>();
            if (architectureInstructions == null) architectureInstructions = new List<Instruction>();
            if (architectureRegisters == null) architectureRegisters = new List<Register>();
            if (architectureModes == null) architectureModes = new List<AddressingModes>();

            this.ArchitectureRegisters = architectureRegisters;

            // Reset the pointer and clear the existing stack array
            stackPointer = 0;
            Array.Clear(Stack, 0, Stack.Length);
            
            var result = new ExecutionResult();
            var errors = new List<string>();
            var parsedInstructions = new List<Instruction>();

            for (int i = 0; i < Registers.Length; i++)
            {
                Registers[i] = 0;
            }

            for (int i = 0; i < userCode.Count; i++)
            {
                string line = userCode[i].Trim();
                if (line == "") continue;

                string[] parts = line.Split(new char[] { ' ' }, 2);
                string mnemonic = parts[0].ToUpper();
                string operand = parts.Length > 1 ? parts[1].Trim() : "";

                Instruction instrDef = architectureInstructions.Find(ins => string.Compare(ins.Mnemonics, mnemonic, true) == 0);

                if (instrDef == null)
                {
                    errors.Add("Line " + (i + 1) + ": Unknown instruction '" + mnemonic + "'");
                    continue;
                }

                // --- INSTRUCTION FORMATTING LOGIC ---
                // 1. Identify the Addressing Mode by checking for symbols in the operand string
                AddressingModes matchedMode = architectureModes.Find(m =>
                    !string.IsNullOrEmpty(m.AddressingModeSymbol) &&
                    operand.Contains(m.AddressingModeSymbol)
                );

                // 2. Default to Direct if no symbol matches
                if (matchedMode == null)
                {
                    matchedMode = architectureModes.Find(m => m.AddressingModeName.Contains("Direct"));
                }

                if (matchedMode != null)
                {
                    // Split operands (e.g., "R1, $[R3]" -> ["R1", "$[R3]"])
                    //string[] opParts = operand.Split(',').Select(p => p.Trim()).ToArray();
                    string[] opParts = SplitOperandsSafe(operand);

                    // Define characters that wrap operands (brackets, symbols, etc.)
                    char[] wrappers = new char[] { '[', ']', '(', ')', '$', '!', '#', '@' };

                    for (int j = 0; j < opParts.Length; j++)
                    {
                        // 1. Start with the trimmed raw string
                        string clean = opParts[j].Trim();

                        // 2. Remove the specific addressing mode symbol (e.g., "$")
                        if (!string.IsNullOrEmpty(matchedMode.AddressingModeSymbol))
                        {
                            clean = clean.Replace(matchedMode.AddressingModeSymbol, "");
                        }

                        // 3. Trim away structural characters from the ends (the "wrappers")
                        // This leaves the middle (like "R1" or "0x0A") intact.
                        opParts[j] = clean.Trim(wrappers);
                    }

                    // Pass the cleaned array to the binary generator
                    // Note: Inside GenerateInstructionBinary, we now rely on ArchitectureRegisters 
                    // rather than just checking if it starts with 'R'.
                    string binary = GenerateInstructionBinary(instrDef, matchedMode, opParts);

                    result.InstructionDetails.Add(new InstructionMapping
                    {
                        LineNumber = i + 1,
                        AssemblyCode = line,
                        //BinaryFormat = binary
                    });
                }

                parsedInstructions.Add(new Instruction
                {
                    InstructionID = instrDef.InstructionID,
                    Mnemonics = mnemonic,
                    DestinationOperand = instrDef.DestinationOperand,
                    Action = operand,
                    ArchitectureID = instrDef.ArchitectureID
                });
            }

            if (errors.Count > 0)
            {
                result.Success = false;
                result.Errors = errors;
                return result;
            }

            Instructions = parsedInstructions;
            currentStep = 0;

            while (true)
            {
                var stepResult = StepForwardSafe(architectureModes);
                if (!stepResult.Success)
                {
                    if (stepResult.ErrorMessage != "No more instructions to execute.")
                        result.Errors.Add(stepResult.ErrorMessage);
                    break;
                }
            }


            result.Success = result.Errors.Count == 0;
            result.Registers = Registers;
            result.Memory = Memory;
            result.Stack = Stack;
            result.Flags = Flags;

            // ADD THIS SMALL BLOCK HERE:
            for (int r = 0; r < Memory.GetLength(0); r++)
            {
                for (int c = 0; c < Memory.GetLength(1); c++)
                {
                    if (Memory[r, c] != 0)
                    {
                        int flatAddress = (r * Memory.GetLength(1)) + c;
                        result.MemorySummary[flatAddress] = Memory[r, c];
                    }
                }
            }

            
            // ADD THE STACK SCAN HERE:
            for (int i = 0; i < Stack.Length; i++)
            {
                if (Stack[i] != 0)
                {
                    result.StackSummary[i] = Stack[i];
                }
            }

            // CRITICAL: Nullify both to keep the JSON tiny
            result.Memory = null;
            result.StackPointer = this.stackPointer;
            result.Stack = null;
            return result;
        }

        public InstructionExecutionResult StepForwardSafe(List<AddressingModes> architectureModes)
        {
            var result = new InstructionExecutionResult();

            if (currentStep >= Instructions.Count)
            {
                result.Success = false;
                result.ErrorMessage = "No more instructions to execute.";
                return result;
            }

            // --- 1. DECLARE VARIABLES ONLY ONCE ---
            Instruction instr = Instructions[currentStep];
            //string[] operands = instr.Action.Split(new char[] { ',' }, StringSplitOptions.RemoveEmptyEntries);
            string[] operands = SplitOperandsSafe(instr.Action);
            string mnem = instr.Mnemonics.ToUpper().Trim();
            int destIdx = instr.DestinationOperand - 1;

            // --- 2. NEW: INTERCEPT SPECIAL INSTRUCTIONS ---
            if (mnem == "JMP" || mnem == "PUSH" || mnem == "POP" || mnem == "IN" || mnem == "OUT")
            {
                try
                {
                    // Renamed to 'interceptResult' to avoid collision with the 'result' defined at the top of the method
                    var interceptResult = new InstructionExecutionResult { Success = true, ErrorMessage = "Execution successful" };

                    if (mnem == "JMP")
                    {
                        var target = GetOperandValueSafe(operands[0].Trim(), architectureModes);
                        if (target.Success)
                        {
                            currentStep = target.Value;
                            interceptResult.ErrorMessage = "Jumped to " + target.Value;
                            return interceptResult;
                        }
                        return new InstructionExecutionResult { Success = false, ErrorMessage = "Invalid Jump Target" };
                    }
                    else if (mnem == "PUSH")
                    {
                        var val = GetOperandValueSafe(operands[0].Trim(), architectureModes);
                        if (val.Success)
                        {
                            if (stackPointer < Stack.Length)
                            {
                                Stack[stackPointer++] = val.Value;
                            }
                            else return new InstructionExecutionResult { Success = false, ErrorMessage = "Stack Overflow!" };
                        }
                        else return new InstructionExecutionResult { Success = false, ErrorMessage = "Invalid Push Source" };
                    }
                    else if (mnem == "POP")
                    {
                        if (stackPointer > 0)
                        {
                            int val = Stack[--stackPointer];
                            var popRes = SetDestinationValueSafe(operands[0].Trim(), val, architectureModes);
                            if (!popRes.Success) return popRes;
                        }
                        else return new InstructionExecutionResult { Success = false, ErrorMessage = "Stack Underflow!" };
                    }
                    else if (mnem == "IN")
                    {
                        Random rnd = new Random();
                        int randomInput = rnd.Next(1, 100);
                        var inRes = SetDestinationValueSafe(operands[0].Trim(), randomInput, architectureModes);
                        if (!inRes.Success) return inRes;
                        interceptResult.ErrorMessage = $"Input Received: {randomInput}";
                    }
                    else if (mnem == "OUT")
                    {
                        var val = GetOperandValueSafe(operands[0].Trim(), architectureModes);
                        if (val.Success)
                        {
                            interceptResult.LastOutput = val.Value.ToString();
                        }
                        else return new InstructionExecutionResult { Success = false, ErrorMessage = "Invalid Output Source" };
                    }

                    currentStep++;
                    return interceptResult;
                }
                catch (Exception ex)
                {
                    return new InstructionExecutionResult { Success = false, ErrorMessage = "Intercept Error: " + ex.Message };
                }
            }


            // --- 3. RUN VALIDATION (For standard math instructions) ---
            var validation = ValidateOperands(operands, destIdx, architectureModes);
            if (!validation.Valid)
            {
                result.Success = false;
                result.ErrorMessage = $"Line {currentStep + 1}: {validation.Message}";
                return result;
            }

            // --- 4. FETCH OPERAND VALUES ---
            Dictionary<string, int> operandValues = new Dictionary<string, int>();
            for (int i = 0; i < operands.Length; i++)
            {
                var opResult = GetOperandValueSafe(operands[i].Trim(), architectureModes);
                if (!opResult.Success)
                {
                    result.Success = false;
                    result.ErrorMessage = $"Line {currentStep + 1}: {opResult.Message}";
                    return result;
                }
                operandValues["operand" + i] = opResult.Value;
            }

            // --- 5. PREPARE AND EXECUTE JAVA CODE ---
            string userJavaCode = GetJavaCode(instr.InstructionID);
            string assignments = "";
            for (int i = 0; i < operands.Length; i++)
            {
                string varName = "Operand" + (i + 1);
                int value = operandValues["operand" + i];
                assignments += $"int {varName} = {value};\n";
            }

            string javaCodeToExecute = assignments + userJavaCode;
            var execResult = ExecuteJavaInstruction(javaCodeToExecute);

            if (execResult.HasError)
            {
                result.Success = false;
                result.ErrorMessage = $"Line {currentStep + 1}: {execResult.ErrorMessage}";
                return result;
            }

            // --- 6. WRITE-BACK RESULT ---
            if (destIdx >= 0 && destIdx < operands.Length)
            {
                string destinationString = operands[destIdx].Trim();
                var destResult = SetDestinationValueSafe(destinationString, execResult.Result, architectureModes);

                if (!destResult.Success)
                {
                    result.Success = false;
                    result.ErrorMessage = $"Line {currentStep + 1}: {destResult.ErrorMessage}";
                    return result;
                }
            }

            // --- 7. UPDATE FLAGS AND STATE ---
            int op1 = operandValues.ContainsKey("operand0") ? operandValues["operand0"] : 0;
            int op2 = operandValues.ContainsKey("operand1") ? operandValues["operand1"] : 0;

            // List of instructions that SHOULD NOT change the flags
            var nonFlagInstructions = new[] { "JMP", "OUT", "STORE", "PUSH" };

            if (!nonFlagInstructions.Contains(mnem.ToUpper()))
            {
                // Pass the masked result here to ensure Sign/Zero flags are accurate
                UpdateFlags(execResult.Result, op1, op2, mnem);
            }

            currentStep++;
            SaveState(instr);

            result.Success = true;
            result.ErrorMessage = "Execution successful";
            return result;
        }

        private class JavaExecutionResult
        {
            public int Result;
            public bool HasError;
            public string ErrorMessage;
        }

        private JavaExecutionResult ExecuteJavaInstruction(string javaCodeFromDB)
        {
            var result = new JavaExecutionResult();
            string className = "TempInstruction";
            string tempFolder = Path.GetTempPath();
            string javaFile = Path.Combine(tempFolder, className + ".java");

            try
            {
                string fullJavaCode = $@"
public class {className} {{
    public static void main(String[] args) {{
        int result = 0;
        try {{
            {javaCodeFromDB} 
            System.out.print(result);
        }} catch (Exception e) {{
            System.err.print(e.getMessage());
            System.exit(1);
        }}
    }}
}}";

                File.WriteAllText(javaFile, fullJavaCode);

                // 1. Compile
                var javac = new Process();
                javac.StartInfo.FileName = "javac";
                javac.StartInfo.Arguments = $"\"{className}.java\""; // Use filename only
                javac.StartInfo.WorkingDirectory = tempFolder;      // Set working dir
                javac.StartInfo.CreateNoWindow = true;
                javac.StartInfo.RedirectStandardError = true;
                javac.StartInfo.UseShellExecute = false;
                javac.Start();

                string compileErrors = javac.StandardError.ReadToEnd();
                javac.WaitForExit();

                if (javac.ExitCode != 0)
                {
                    result.HasError = true;
                    result.ErrorMessage = "Compile Error: " + compileErrors;
                    return result;
                }

                // 2. Execute
                var java = new Process();
                java.StartInfo.FileName = "java";
                java.StartInfo.Arguments = $"-cp . {className}"; // Use current dir classpath
                java.StartInfo.WorkingDirectory = tempFolder;    // Run from temp folder
                java.StartInfo.RedirectStandardOutput = true;
                java.StartInfo.RedirectStandardError = true;
                java.StartInfo.UseShellExecute = false;
                java.StartInfo.CreateNoWindow = true;
                java.Start();

                // READ OUTPUT BEFORE WAITFOREXIT to prevent buffer hanging
                string output = java.StandardOutput.ReadToEnd();
                string runtimeErrors = java.StandardError.ReadToEnd();

                if (!java.WaitForExit(3000))
                {
                    java.Kill();
                    result.HasError = true;
                    result.ErrorMessage = "Timeout (Process Hung)";
                    return result;
                }

                if (java.ExitCode != 0)
                {
                    result.HasError = true;
                    result.ErrorMessage = "Runtime Error: " + runtimeErrors;
                    return result;
                }

                if (int.TryParse(output.Trim(), out int numericResult))
                {
                    result.Result = numericResult;
                    result.HasError = false;
                }
                else
                {
                    result.HasError = true;
                    result.ErrorMessage = "Java Output Error: Expected integer but got: " + output;
                }

                return result;
            }
            catch (Exception ex)
            {
                result.HasError = true;
                result.ErrorMessage = "C# Exception: " + ex.Message;
                return result;
            }
            finally
            {
                // Cleanup files
                try
                {
                    string classFile = Path.Combine(tempFolder, className + ".class");
                    if (File.Exists(javaFile)) File.Delete(javaFile);
                    if (File.Exists(classFile)) File.Delete(classFile);
                }
                catch { }
            }
        }


        
       

        private OperandResult GetOperandValueSafe(string operand, List<AddressingModes> architectureModes)
        {
            operand = operand.Trim();
            int rows = Memory.GetLength(0);
            int cols = Memory.GetLength(1);

            // 1. INDEXED ADDRESSING (Example: ![R1, 10])
            // Logic: Base Register + Offset
            // Fetch the definitions once at the start of the method
            var indexedDef = architectureModes.FirstOrDefault(m => m.AddressingModeName.Contains("Indexed"));
            var indirectDef = architectureModes.FirstOrDefault(m => m.AddressingModeName.Contains("Indirect"));
            var directMemDef = architectureModes.FirstOrDefault(m => m.AddressingModeName.Contains("Direct"));

            // 1. DYNAMIC INDEXED ADDRESSING (e.g., $[R2, 5])
            if (indexedDef != null && !string.IsNullOrEmpty(indexedDef.AddressingModeSymbol) && operand.StartsWith(indexedDef.AddressingModeSymbol))
            {
                // Clean the string: Remove symbol and ALL brackets first
                string content = operand.Replace(indexedDef.AddressingModeSymbol, "")
                                        .Replace("[", "")
                                        .Replace("]", "")
                                        .Trim();

                // Now content is "R2, 5" instead of "R2, 5]"
                string[] parts = content.Split(',');

                if (parts.Length == 2)
                {
                    var baseReg = GetOperandValueSafe(parts[0].Trim(), architectureModes);

                    // Trim parts[1] so int.TryParse only sees "5"
                    if (baseReg.Success && int.TryParse(parts[1].Trim(), out int offset))
                    {
                        int finalAddr = baseReg.Value + offset;
                        if (finalAddr >= 0 && finalAddr < rows * cols)
                            return new OperandResult { Success = true, Value = Memory[finalAddr / cols, finalAddr % cols] };
                    }
                }
            }

            //// 2. DYNAMIC INDIRECT ADDRESSING
            
            // FIX: DYNAMIC INDIRECT ADDRESSING
            if (indirectDef != null && operand.StartsWith(indirectDef.AddressingModeSymbol))
            {
                string innerPart = operand.Substring(indirectDef.AddressingModeSymbol.Length);

                // First Jump: Get the value inside the register/address (the pointer)
                var firstJump = GetOperandValueSafe(innerPart, architectureModes);

                if (firstJump.Success)
                {
                    int pointerAddress = firstJump.Value;

                    // Second Jump: Get the value stored AT the pointer address
                    if (pointerAddress >= 0 && pointerAddress < rows * cols)
                    {
                        int actualAddress = Memory[pointerAddress / cols, pointerAddress % cols];

                        // Third Jump (Final Data): Get the value at the actual address
                        if (actualAddress >= 0 && actualAddress < rows * cols)
                        {
                            return new OperandResult { Success = true, Value = Memory[actualAddress / cols, actualAddress % cols] };
                        }
                    }
                    return new OperandResult { Success = false, Message = "Indirect pointer out of range." };
                }
            }

            //// NEW: DYNAMIC DIRECT ADDRESSING (e.g., @R1 or @100)
           
            // FIX: DYNAMIC DIRECT ADDRESSING (e.g., @R1 or @100)
            if (directMemDef != null && !string.IsNullOrEmpty(directMemDef.AddressingModeSymbol)
                && operand.StartsWith(directMemDef.AddressingModeSymbol))
            {
                string innerPart = operand.Substring(directMemDef.AddressingModeSymbol.Length).Trim();

                // 1. Get the address (e.g., from R1 or literal 100)
                var addrResult = GetOperandValueSafe(innerPart, architectureModes);

                if (addrResult.Success)
                {
                    int targetAddr = addrResult.Value;
                    // 2. FETCH FROM MEMORY (This is the missing step!)
                    if (targetAddr >= 0 && targetAddr < rows * cols)
                    {
                        return new OperandResult { Success = true, Value = Memory[targetAddr / cols, targetAddr % cols] };
                    }
                    return new OperandResult { Success = false, Message = "Direct address out of range." };
                }
                return addrResult;
            }

            // 3. DIRECT MEMORY
            // Even if you keep brackets [ ] as standard, it's safer to check if the mode exists
            if (operand.StartsWith("[") && operand.EndsWith("]"))
            {
                string addrStr = operand.Substring(1, operand.Length - 2);
                if (int.TryParse(addrStr, out int addr))
                {
                    if (addr >= 0 && addr < rows * cols)
                        return new OperandResult { Success = true, Value = Memory[addr / cols, addr % cols] };
                }
            }

            // 4. REGISTERS (Example: R1)
            int regIndex = ArchitectureRegisters.FindIndex(r => string.Compare(r.Name, operand, true) == 0);
            if (regIndex >= 0)
                return new OperandResult { Success = true, Value = Registers[regIndex] };

            // 5. IMMEDIATE (Example: 10)
            if (int.TryParse(operand, out int imm))
                return new OperandResult { Success = true, Value = imm };

            return new OperandResult { Success = false, Message = "Unknown operand: " + operand };
        }


        private InstructionExecutionResult SetDestinationValueSafe(string destination, int value, List<AddressingModes> architectureModes)
        {
            var result = new InstructionExecutionResult();
            destination = destination.Trim();
            int rows = Memory.GetLength(0);
            int cols = Memory.GetLength(1);

            // Fetch the dynamic symbols from your architecture configuration
            var directDef = architectureModes.FirstOrDefault(m => m.AddressingModeName.Contains("Direct"));
            var indirectDef = architectureModes.FirstOrDefault(m => m.AddressingModeName.Contains("Indirect"));
            var indexedDef = architectureModes.FirstOrDefault(m => m.AddressingModeName.Contains("Indexed"));

            try
            {
                if (directDef != null && destination.StartsWith(directDef.AddressingModeSymbol))
                {
                    string innerPart = destination.Substring(directDef.AddressingModeSymbol.Length);
                    var addrLookup = GetOperandValueSafe(innerPart, architectureModes);

                    if (addrLookup.Success)
                    {
                        int targetAddr = addrLookup.Value;
                        // Write value directly to this memory address
                        Memory[targetAddr / cols, targetAddr % cols] = value;
                        result.Success = true;
                        return result;
                    }
                }
                // 2. DYNAMIC INDEXED DESTINATION (e.g., $[R1, 5])
                if (indexedDef != null && !string.IsNullOrEmpty(indexedDef.AddressingModeSymbol) && destination.StartsWith(indexedDef.AddressingModeSymbol))
                {
                    // Strip symbol and brackets immediately
                    string content = destination.Replace(indexedDef.AddressingModeSymbol, "")
                                                .Replace("[", "")
                                                .Replace("]", "")
                                                .Trim();

                    string[] parts = content.Split(',');

                    if (parts.Length == 2)
                    {
                        var baseLookup = GetOperandValueSafe(parts[0].Trim(), architectureModes);
                        if (baseLookup.Success && int.TryParse(parts[1].Trim(), out int offset))
                        {
                            int finalAddr = baseLookup.Value + offset;
                            if (finalAddr >= 0 && finalAddr < rows * cols)
                            {
                                Memory[finalAddr / cols, finalAddr % cols] = value;
                                result.Success = true;
                                return result;
                            }
                            result.ErrorMessage = $"Indexed address {finalAddr} out of range.";
                        }
                    }
                    result.Success = false;
                    return result;
                }

                // NEW: DYNAMIC DIRECT DESTINATION (e.g., @R1 or @100)
                if (directDef != null && !string.IsNullOrEmpty(directDef.AddressingModeSymbol) && destination.StartsWith(directDef.AddressingModeSymbol))
                {
                    string innerPart = destination.Substring(directDef.AddressingModeSymbol.Length);
                    // Recursively call to handle the register or address inside
                    return SetDestinationValueSafe(innerPart, value, architectureModes);
                }

                // 3. DIRECT MEMORY DESTINATION: [address]
                if (destination.StartsWith("[") && destination.EndsWith("]"))
                {
                    string rawAddr = destination.Substring(1, destination.Length - 2);
                    if (int.TryParse(rawAddr, out int addr))
                    {
                        if (addr >= 0 && addr < rows * cols)
                        {
                            Memory[addr / cols, addr % cols] = value;
                            result.Success = true;
                            return result;
                        }
                    }
                }

                // 4. REGISTER DESTINATION: R1
                int regIndex = ArchitectureRegisters.FindIndex(r => string.Compare(r.Name, destination, true) == 0);
                if (regIndex >= 0)
                {
                    Registers[regIndex] = value;
                    result.Success = true;
                    return result;
                }

                result.Success = false;
                result.ErrorMessage = $"Invalid destination: '{destination}'. Results can only be saved to Registers or valid Memory addresses.";
            }
            catch (Exception ex)
            {
                result.Success = false;
                result.ErrorMessage = $"Critical error setting destination: {ex.Message}";
            }

            return result;
        }
        
        private string[] SplitOperandsSafe(string operandString)
        {
            if (string.IsNullOrEmpty(operandString)) return new string[0];

            // This Regex splits by comma ONLY if that comma is NOT followed by a ']' 
            // without an opening '[' first (meaning it's not inside brackets)
            return System.Text.RegularExpressions.Regex.Split(operandString, @",(?![^\[]*\])")
                .Select(s => s.Trim())
                .Where(s => !string.IsNullOrEmpty(s))
                .ToArray();
        }

        private string GetJavaCode(int instructionId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT Action FROM Instruction WHERE InstructionID=@InstructionID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@InstructionID", instructionId);
                    var result = cmd.ExecuteScalar();
                    return result?.ToString() ?? "";
                }
            }
        }

        private void SaveState(Instruction instr)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                // FIX: Build the MemorySummary locally from the current Memory array
                var memSummary = new Dictionary<int, int>();
                int rows = Memory.GetLength(0);
                int cols = Memory.GetLength(1);
                for (int r = 0; r < rows; r++)
                {
                    for (int c = 0; c < cols; c++)
                    {
                        if (Memory[r, c] != 0)
                        {
                            int flatAddr = (r * cols) + c;
                            memSummary[flatAddr] = Memory[r, c];
                        }
                    }
                }

                // FIX: Build the StackSummary locally from the current Stack array
                var stSummary = new Dictionary<int, int>();
                for (int i = 0; i < Stack.Length; i++)
                {
                    if (Stack[i] != 0) stSummary[i] = Stack[i];
                }

                // Serialize the local dictionaries we just built
                string memoryDelta = System.Text.Json.JsonSerializer.Serialize(memSummary);
                string stackDelta = System.Text.Json.JsonSerializer.Serialize(stSummary);

                string registerSnapshot = string.Join(",", Registers);
                string flagSnapshot = string.Join(",", Flags);

                string query = @"INSERT INTO ExecutionState
                 (ArchitectureID, StepNumber, InstructionID, RegisterSnapshot, 
                  StackSnapshot, MemorySnapshot, FlagRegisterSnapshot, InstructionSnapshot)
                 VALUES (@ArchID, @Step, @InstrID, @Reg, @Stack, @Mem, @Flags, @Snap)";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchID", architectureId);
                    cmd.Parameters.AddWithValue("@Step", currentStep + 1);
                    cmd.Parameters.AddWithValue("@InstrID", instr.InstructionID);
                    cmd.Parameters.AddWithValue("@Reg", registerSnapshot);
                    cmd.Parameters.AddWithValue("@Stack", stackDelta);
                    cmd.Parameters.AddWithValue("@Mem", memoryDelta);
                    cmd.Parameters.AddWithValue("@Flags", flagSnapshot);
                    cmd.Parameters.AddWithValue("@Snap", instr.Mnemonics + " " + instr.Action);
                    cmd.ExecuteNonQuery();
                }
            }
        }



        private (bool Valid, string Message) ValidateOperands(string[] operands, int destIdx, List<AddressingModes> architectureModes)
        {
            int referenceCount = 0; // Tracks Registers, Memory, Indirect, or Indexed references
            int immediateCount = 0;

            // Extract symbols into a list for quick checking
            var dynamicSymbols = architectureModes
                .Where(m => !string.IsNullOrEmpty(m.AddressingModeSymbol))
                .ToList();

            for (int i = 0; i < operands.Length; i++)
            {
                string op = operands[i].Trim().ToUpper();
                bool isDestination = (i == destIdx);

                // 1. DYNAMIC SYMBOL CHECK (Direct, Indirect, Indexed, etc.)
                // We check if the operand starts with ANY symbol defined in your architecture
                // Inside the for loop in ValidateOperands...
                var matchedMode = dynamicSymbols.FirstOrDefault(m =>
                    !string.IsNullOrEmpty(m.AddressingModeSymbol) &&
                    op.StartsWith(m.AddressingModeSymbol.ToUpper()));

                if (matchedMode != null)
                {
                    referenceCount++;

                    // 1. Clean the operand exactly like we do in the execution logic
                    string cleanOp = op.Replace(matchedMode.AddressingModeSymbol.ToUpper(), "")
                                       .Replace("[", "")
                                       .Replace("]", "")
                                       .Trim();

                    // 2. Handle Indexed Mode (detect by the comma)
                    if (cleanOp.Contains(","))
                    {
                        string[] parts = cleanOp.Split(',');
                        if (parts.Length != 2)
                            return (false, $"Syntax Error: Indexed mode '{op}' must have exactly two components (Base, Offset).");

                        // Validate both parts (e.g., R2 and 5)
                        foreach (var part in parts)
                        {
                            string p = part.Trim();
                            bool isValid = int.TryParse(p, out _) ||
                                           ArchitectureRegisters.Exists(r => string.Compare(r.Name, p, true) == 0);
                            if (!isValid)
                                return (false, $"Syntax Error: '{p}' is not a valid register or address in {op}.");
                        }
                    }
                    else
                    {
                        // 3. Handle Direct/Indirect Mode (Single component like #R1 or @R1)
                        bool isValid = int.TryParse(cleanOp, out _) ||
                                       ArchitectureRegisters.Exists(r => string.Compare(r.Name, cleanOp, true) == 0);

                        if (!isValid)
                            return (false, $"Syntax Error: '{cleanOp}' is not a valid register or address.");
                    }

                    continue;
                }

                // 2. STANDARD MEMORY REFERENCE: [address]
                if (op.StartsWith("[") && op.EndsWith("]"))
                {
                    referenceCount++;
                    string addrContent = op.Substring(1, op.Length - 2);

                    // Validate that the content inside [ ] is either a number or a valid register
                    bool isNumeric = int.TryParse(addrContent, out _);
                    bool isRegister = ArchitectureRegisters.Exists(r => string.Compare(r.Name, addrContent, true) == 0);

                    if (!isNumeric && !isRegister)
                    {
                        return (false, $"Invalid memory format: {op}. Content inside brackets must be a number or register.");
                    }
                }
                // 3. REGISTER REFERENCE: R0, R1, etc. (Standard no-symbol)
                else if (ArchitectureRegisters.Exists(r => string.Compare(r.Name, op, true) == 0))
                {
                    referenceCount++;
                }
                // 4. IMMEDIATE (LITERAL NUMBER): 10, 0xFF, etc.
                else if (int.TryParse(op, out _))
                {
                    immediateCount++;
                    // You cannot write a result back to a constant number
                    if (isDestination)
                    {
                        return (false, $"Semantic Error: Operand {i + 1} is an immediate value ({op}). You cannot save a result to a constant.");
                    }
                }
                else
                {
                    return (false, $"Syntax Error: Unknown operand '{op}'.");
                }
            }

            // THE CORE RULE: At least one must be a register or memory reference
            if (referenceCount == 0)
            {
                return (false, "Invalid Instruction: At least one operand must be a register or a memory reference (cannot perform operations on two literals with no destination).");
            }

            return (true, "");
        }


        private void UpdateFlags(int result, int op1, int op2, string mnemonic)
        {
            // 1. Determine bus size from the existing Register list
            int busSize = ArchitectureRegisters.Count > 0 ? ArchitectureRegisters[0].RegisterSize : 16;

            // 2. Define the mask and sign bit based on that size
            long maxVal = (1L << busSize) - 1;
            long signBit = 1L << (busSize - 1);

            mnemonic = mnemonic.ToUpper();

            // --- 3. Zero & Sign Flags ---
            // We mask the result with maxVal so that we only check the bits 
            // that actually "exist" in your simulated registers.
            Flags[ZERO_INDEX] = ((result & maxVal) == 0);
            Flags[SIGN_INDEX] = ((result & signBit) != 0);

            // --- 4. Carry & Overflow (Instruction Specific) ---
            if (mnemonic == "ADD")
            {
                Flags[CARRY_INDEX] = (result > maxVal || result < 0);
                Flags[OVERFLOW_INDEX] = ((op1 > 0 && op2 > 0 && (result & signBit) != 0) ||
                                         (op1 < 0 && op2 < 0 && (result & signBit) == 0));
            }
            else if (mnemonic == "SUB" || mnemonic == "CMP")
            {
                Flags[CARRY_INDEX] = ((uint)op1 < (uint)op2);
                Flags[OVERFLOW_INDEX] = ((op1 > 0 && op2 < 0 && (result & signBit) != 0) ||
                                         (op1 < 0 && op2 > 0 && (result & signBit) == 0));
            }
            else if (mnemonic == "MUL")
            {
                Flags[CARRY_INDEX] = (result > maxVal);
                Flags[OVERFLOW_INDEX] = (result > maxVal);
            }
            else if (mnemonic == "SHL")
            {
                if (op2 > 0 && op2 <= busSize)
                    Flags[CARRY_INDEX] = ((op1 << (op2 - 1)) & signBit) != 0;
                else
                    Flags[CARRY_INDEX] = false;
            }
            else if (mnemonic == "SHR")
            {
                if (op2 > 0 && op2 <= busSize)
                    Flags[CARRY_INDEX] = ((op1 >> (op2 - 1)) & 1) != 0;
                else
                    Flags[CARRY_INDEX] = false;
            }
            else if (mnemonic == "AND" || mnemonic == "OR" || mnemonic == "XOR" || mnemonic == "NOT" ||
                     mnemonic == "SET" || mnemonic == "MOV" || mnemonic == "LOAD" || mnemonic == "CLR")
            {
                // These typically reset carry/overflow in most architectures
                Flags[CARRY_INDEX] = false;
                Flags[OVERFLOW_INDEX] = false;
            }
        }


        //private void UpdateFlags(int result, int op1, int op2, string mnemonic)
        //{
        //    // 1. Get the shared context for evaluation
        //    int busSize = ArchitectureRegisters.Count > 0 ? ArchitectureRegisters[0].RegisterSize : 16;
        //    long maxVal = (1L << busSize) - 1;
        //    long signBit = 1L << (busSize - 1);
        //    mnemonic = mnemonic.ToUpper();

        //    // 2. Iterate through ALL registers that are marked as Flags
        //    // This handles both standard (Z, S, C, V) and user-created ones
        //    for (int i = 0; i < ArchitectureRegisters.Count; i++)
        //    {
        //        var reg = ArchitectureRegisters[i];

        //        if (!reg.FlagStatus) continue;

        //        // 3. If there is a custom Action, evaluate it
        //        if (!string.IsNullOrWhiteSpace(reg.Action))
        //        {
        //            // This calls your Java/Logic evaluator
        //            // result, op1, op2, mnemonic, busSize are passed as context
        //            Registers[i] = ExecuteDynamicAction(reg.Action, result, op1, op2, mnemonic, busSize);
        //        }
        //        else
        //        {
        //            // 4. Fallback: Standard Logic if Action is empty (Optional)
        //            // You can map specific names to your old logic to keep it working
        //            UpdateStandardFlagLogic(i, reg.Name, result, op1, op2, mnemonic, maxVal, signBit, busSize);
        //        }
        //    }
        //}

        //private int ExecuteDynamicAction(string action, int result, int op1, int op2, string mnemonic, int busSize)
        //{
        //    try
        //    {
        //        // Here you would use your existing Java execution bridge.
        //        // It wraps the 'action' string into a small class and returns 1 or 0.
        //        // For now, we'll assume the bridge returns the integer result.
        //        return _javaService.ExecuteSnippet(action, result, op1, op2, mnemonic, busSize);
        //    }
        //    catch
        //    {
        //        return 0; // Default to 0 on error
        //    }
        //}

        //-------------------------------------------------Instruction Format Creation--------------------------------
            public string GenerateInstructionBinary(Instruction instr, AddressingModes mode, string[] operands)
        {
            string binaryResult = instr.Opcode; // e.g. "0100"
            binaryResult += mode.AddressingModeCode; // e.g. "01"

            foreach (var op in operands)
            {
                // Replace: if (op.StartsWith("R", StringComparison.OrdinalIgnoreCase))
                // With this:

                bool isRegister = ArchitectureRegisters.Any(r =>
                    string.Equals(r.Name, op, StringComparison.OrdinalIgnoreCase));

                if (isRegister)
                {
                    binaryResult += GetRegisterCode(op, instr.ArchitectureID);
                }
                else
                {
                    binaryResult += ConvertToBinary(op, 8);
                }
            }
            return binaryResult;
        }

        private string ConvertToBinary(string value, int length)
        {
            try
            {
                // Handle Hex (0x) or Decimal
                int numericVal = value.StartsWith("0x")
                    ? Convert.ToInt32(value.Substring(2), 16)
                    : int.Parse(value);

                return Convert.ToString(numericVal, 2).PadLeft(length, '0');
            }
            catch
            {
                return new string('0', length); // Return zeros if input is invalid
            }
        }

        private string GetRegisterCode(string registerName, int architectureId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                // We look for the binary code assigned to the register name (e.g., "R0")
                string query = "SELECT RegisterCode FROM Register WHERE Name = @Name AND ArchitectureID = @ArchId";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@Name", registerName.ToUpper().Trim());
                    cmd.Parameters.AddWithValue("@ArchId", architectureId);

                    var result = cmd.ExecuteScalar();

                    // If found, return the code (e.g., "001"), otherwise return a "failure" string
                    return result != null ? result.ToString() : "000";
                }
            }
        }
    }
}
