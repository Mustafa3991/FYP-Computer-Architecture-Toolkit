using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using Microsoft.Data.SqlClient;
using ComputerArchitectureAPI.Models;


namespace ComputerArchitectureAPI.Data.Services
{
    public class ExecutionService
    {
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
            Flags = new bool[8];

            Instructions = instructions ?? new List<Instruction>();
            currentStep = 0;
        }

        public class InstructionExecutionResult
        {
            public bool Success { get; set; }
            public string ErrorMessage { get; set; }
        }

        public class ExecutionResult
        {
            public bool Success;
            public List<string> Errors = new List<string>();
            public int[] Registers;
            public int[,] Memory;
            public int[] Stack;
            public bool[] Flags;
        }

        // ------------------- STEP FORWARD -------------------
        public InstructionExecutionResult StepForwardSafe()
        {
            var result = new InstructionExecutionResult();

            if (currentStep >= Instructions.Count)
            {
                result.Success = false;
                result.ErrorMessage = "No more instructions to execute.";
                return result;
            }

            Instruction instr = Instructions[currentStep];

            string[] operands = instr.Action.Split(new char[] { ',' }, StringSplitOptions.RemoveEmptyEntries);

            Dictionary<string, int> operandValues = new Dictionary<string, int>();
            for (int i = 0; i < operands.Length; i++)
            {
                var opResult = GetOperandValueSafe(operands[i].Trim());
                if (!opResult.Success)
                {
                    result.Success = false;
                    result.ErrorMessage = $"Line {currentStep + 1}: {opResult.Message}";
                    return result;
                }
                operandValues["operand" + i] = opResult.Value;
            }

            string userJavaCode = GetJavaCode(instr.InstructionID);

            string assignments = "";
            for (int i = 0; i < operands.Length; i++)
            {
                string varName = "A" + (i + 1);
                int value = operandValues["operand" + i];
                assignments += $"int {varName} = {value};\n";
            }

            string javaCodeToExecute =
                    $@"{assignments}
            result = 0;
            try {{
                {userJavaCode}   
            }} catch (Exception e) {{
                e.printStackTrace();
                result = 0;
            }}
            return result;";

            var execResult = ExecuteJavaInstruction(javaCodeToExecute);
            if (execResult.HasError)
            {
                result.Success = false;
                result.ErrorMessage = $"Line {currentStep + 1}: {execResult.ErrorMessage}";
                return result;
            }

            var destResult = SetDestinationValueSafe(instr.DestinationOperand, execResult.Result);
            if (!destResult.Success)
            {
                result.Success = false;
                result.ErrorMessage = $"Line {currentStep + 1}: {destResult.ErrorMessage}";
                return result;
            }

            currentStep++;
            result.Success = true;
            result.ErrorMessage = execResult.ErrorMessage; 
            return result;
        }




        // ------------------- EXECUTE PROGRAM -------------------
        public ExecutionResult ExecuteProgram(List<string> userCode, List<Instruction> architectureInstructions, List<Register> architectureRegisters)
        {
            this.ArchitectureRegisters = architectureRegisters;
            var result = new ExecutionResult();
            var errors = new List<string>();
            var parsedInstructions = new List<Instruction>();

            for (int i = 0; i < Registers.Length; i++)
            {
                if (Registers[i] == 0)
                    Registers[i] = i + 1; 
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

                parsedInstructions.Add(new Instruction
                {
                    InstructionID = instrDef.InstructionID,
                    Mnemonics = mnemonic,
                    DestinationOperand = instrDef.DestinationOperand,
                    Action = operand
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
                var stepResult = StepForwardSafe();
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
                string fullJavaCode =
                        $@"public class {className} {{
                    public static int execute() {{
                        int result = 0;
                        try {{
                            {javaCodeFromDB}
                        }} catch (Exception e) {{
                            e.printStackTrace();
                            result = 0;
                        }}
                        return result;
                    }}
                    public static void main(String[] args) {{
                        System.out.println(execute());
                    }}
                }}";

                File.WriteAllText(javaFile, fullJavaCode);

                var javac = new Process();
                javac.StartInfo.FileName = "javac";
                javac.StartInfo.Arguments = javaFile;
                javac.StartInfo.RedirectStandardOutput = true;
                javac.StartInfo.RedirectStandardError = true;
                javac.StartInfo.UseShellExecute = false;
                javac.Start();

                string compileErrors = javac.StandardError.ReadToEnd();
                javac.WaitForExit();

                if (javac.ExitCode != 0)
                {
                    result.HasError = true;
                    result.ErrorMessage = "Compilation error:\n" + compileErrors;
                    return result;
                }

                var java = new Process();
                java.StartInfo.FileName = "java";
                java.StartInfo.Arguments = "-cp \"" + tempFolder + "\" " + className;
                java.StartInfo.RedirectStandardOutput = true;
                java.StartInfo.RedirectStandardError = true;
                java.StartInfo.UseShellExecute = false;
                java.Start();

                bool finished = java.WaitForExit(3000);
                if (!finished)
                {
                    try { java.Kill(); } catch { }
                    result.HasError = true;
                    result.ErrorMessage = "Java execution timed out (possible infinite loop).";
                    return result;
                }

                string output = java.StandardOutput.ReadToEnd().Trim();
                string runtimeErrors = java.StandardError.ReadToEnd().Trim();

                if (java.ExitCode != 0)
                {
                    result.HasError = true;
                    result.ErrorMessage = "Runtime error:\n" + runtimeErrors;
                    return result;
                }

                if (!int.TryParse(output, out int numericResult))
                    numericResult = 0;

                result.Result = numericResult;
                result.HasError = false;
                result.ErrorMessage = output;
                return result;
            }
            catch (Exception ex)
            {
                result.HasError = true;
                result.ErrorMessage = "Execution error: " + ex.Message;
                return result;
            }
            finally
            {
                try
                {
                    if (File.Exists(javaFile)) File.Delete(javaFile);
                    string classFile = Path.Combine(tempFolder, className + ".class");
                    if (File.Exists(classFile)) File.Delete(classFile);
                }
                catch { }
            }
        }


        private class OperandResult
        {
            public bool Success;
            public string Message;
            public int Value;
        }

        private OperandResult GetOperandValueSafe(string operand)
        {
            operand = operand.Trim();

            if (operand.StartsWith("[") && operand.EndsWith("]"))
            {
                if (!int.TryParse(operand.Substring(1, operand.Length - 2), out int addr))
                    return new OperandResult { Success = false, Message = "Invalid memory address." };

                int rows = Memory.GetLength(0);
                int cols = Memory.GetLength(1);
                if (addr < 0 || addr >= rows * cols)
                    return new OperandResult { Success = false, Message = "Memory address out of range." };

                return new OperandResult { Success = true, Value = Memory[addr / cols, addr % cols] };
            }

            if (int.TryParse(operand, out int imm))
                return new OperandResult { Success = true, Value = imm };

            int regIndex = -1;
            for (int i = 0; i < ArchitectureRegisters.Count; i++)
            {
                if (string.Compare(ArchitectureRegisters[i].Name, operand, true) == 0)
                {
                    regIndex = i;
                    break;
                }
            }
            if (regIndex >= 0)
                return new OperandResult { Success = true, Value = Registers[regIndex] };

            return new OperandResult { Success = false, Message = "Unknown operand: " + operand };
        }

        private InstructionExecutionResult SetDestinationValueSafe(int destinationIndex, int value)
        {
            var result = new InstructionExecutionResult();
            if (destinationIndex >= 0 && destinationIndex < Registers.Length)
            {
                Registers[destinationIndex] = value;
                result.Success = true;
                return result;
            }

            result.Success = false;
            result.ErrorMessage = $"Invalid destination operand index: {destinationIndex}";
            return result;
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
                string memorySnapshot = string.Join(",", FlattenMemory());
                string registerSnapshot = string.Join(",", Registers);
                string stackSnapshot = string.Join(",", Stack);
                string flagSnapshot = string.Join(",", Flags);

                string query = @"INSERT INTO ExecutionState
                                 (ArchitectureID, StepNumber, InstructionID, RegisterSnapshot, StackSnapshot, MemorySnapshot, FlagRegisterSnapshot, InstructionSnapshot)
                                 VALUES (@ArchitectureID, @StepNumber, @InstructionID, @RegisterSnapshot, @StackSnapshot, @MemorySnapshot, @FlagRegisterSnapshot, @InstructionSnapshot)";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchitectureID", architectureId);
                    cmd.Parameters.AddWithValue("@StepNumber", currentStep + 1);
                    cmd.Parameters.AddWithValue("@InstructionID", instr.InstructionID);
                    cmd.Parameters.AddWithValue("@RegisterSnapshot", registerSnapshot);
                    cmd.Parameters.AddWithValue("@StackSnapshot", stackSnapshot);
                    cmd.Parameters.AddWithValue("@MemorySnapshot", memorySnapshot);
                    cmd.Parameters.AddWithValue("@FlagRegisterSnapshot", flagSnapshot);
                    cmd.Parameters.AddWithValue("@InstructionSnapshot", instr.Mnemonics + " " + instr.DestinationOperand);
                    cmd.ExecuteNonQuery();
                }
            }
        }

        private IEnumerable<int> FlattenMemory()
        {
            for (int r = 0; r < Memory.GetLength(0); r++)
                for (int c = 0; c < Memory.GetLength(1); c++)
                    yield return Memory[r, c];
        }
    }


    public class ExecutionResult
    {
        public bool Success;
        public List<string> Errors = new List<string>();
        public int[] Registers;
        public int[,] Memory;
        public int[] Stack;
        public bool[] Flags;
    }
}
