using System;
using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using ComputerArchitectureAPI.Models;
using ComputerArchitectureAPI.Data;
using ComputerArchitectureToolkitAPI.Models;

namespace ComputerArchitectureAPI.Data.Services
{
    public class ArchitectureService
    {
        //-------------------- Architectures --------------------


        public bool AddArchitecture(Architecture model)
        {
            if (model == null) throw new ArgumentNullException(nameof(model));

            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                // 1. Added UpdatedOn and CreatedOn to the column list and values
                string query = @"INSERT INTO Architecture 
                         (Name, MemorySize, StackSize, BusSize, NumberOfRegisters, NumberOfInstructions, CreatedOn, UpdatedOn) 
                         VALUES (@Name, @MemorySize, @StackSize, @BusSize, @NumberOfRegisters, @NumberOfInstructions, @CreatedOn, @UpdatedOn);
                         SELECT CAST(SCOPE_IDENTITY() as int);";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@Name", string.IsNullOrEmpty(model.Name) ? (object)DBNull.Value : model.Name);
                    cmd.Parameters.AddWithValue("@MemorySize", model.MemorySize);
                    cmd.Parameters.AddWithValue("@StackSize", model.StackSize);
                    cmd.Parameters.AddWithValue("@BusSize", model.BusSize);
                    cmd.Parameters.AddWithValue("@NumberOfRegisters", model.NumberOfRegisters);
                    cmd.Parameters.AddWithValue("@NumberOfInstructions", model.NumberOfInstructions);

                    // 2. Pass the current timestamp for both fields
                    DateTime now = DateTime.Now;
                    cmd.Parameters.AddWithValue("@CreatedOn", now);
                    cmd.Parameters.AddWithValue("@UpdatedOn", now);

                    object result = cmd.ExecuteScalar();
                    if (result != null && result != DBNull.Value)
                    {
                        model.ArchitectureID = Convert.ToInt32(result);
                        return true;
                    }
                    return false;
                }
            }
        }


        public List<Architecture> GetAllArchitectures()
        {
            var list = new List<Architecture>();
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM Architecture";
                using (var cmd = new SqlCommand(query, conn))
                using (var reader = cmd.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        list.Add(new Architecture
                        {
                            ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                            Name = reader["Name"].ToString(),
                            MemorySize = Convert.ToInt32(reader["MemorySize"]),
                            StackSize = Convert.ToInt32(reader["StackSize"]),
                            BusSize = Convert.ToInt32(reader["BusSize"]),
                            NumberOfRegisters = Convert.ToInt32(reader["NumberOfRegisters"]),
                            NumberOfInstructions = Convert.ToInt32(reader["NumberOfInstructions"]),
                        });
                    }
                }
            }
            return list;
        }

        public Architecture GetArchitectureById(int id)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                // Use the exact table name from your DB (Architecture or Architectures)
                string query = "SELECT * FROM Architecture WHERE ArchitectureID = @id";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@id", id);

                    using (var reader = cmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new Architecture
                            {
                                // FIXED: Changed "Id" to "ArchitectureID"
                                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                                Name = reader["Name"].ToString(),
                                MemorySize = Convert.ToInt32(reader["MemorySize"]),
                                StackSize = Convert.ToInt32(reader["StackSize"]),
                                BusSize = Convert.ToInt32(reader["BusSize"]),
                                NumberOfRegisters = Convert.ToInt32(reader["NumberOfRegisters"]),
                                NumberOfInstructions = Convert.ToInt32(reader["NumberOfInstructions"])
                            };
                        }
                    }
                }
            }
            return null;
        }

        //-------------------- Registers --------------------

        public (bool success, string message) AddRegister(Register model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                // ... [Keep your existing validation/BusSize logic here] ...

                // Updated Query to include FlagStatus and RegisterCode
                string query = @"INSERT INTO Register (Name, ArchitectureID, RegisterSize, Action, FlagStatus, RegisterCode)
                         VALUES (@Name, @ArchitectureID, @RegisterSize, @Action, @FlagStatus, @RegisterCode)";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@Name", model.Name);
                    cmd.Parameters.AddWithValue("@ArchitectureID", model.ArchitectureID);
                    cmd.Parameters.AddWithValue("@RegisterSize", model.RegisterSize);

                    // Handling nulls for Action and RegisterCode to prevent DB crashes
                    cmd.Parameters.AddWithValue("@Action", (object)model.Action ?? DBNull.Value);

                    // BIT in SQL maps to bool in C#
                    cmd.Parameters.AddWithValue("@FlagStatus", model.FlagStatus);

                    // Ensure RegisterCode is handled
                    cmd.Parameters.AddWithValue("@RegisterCode", (object)model.RegisterCode ?? DBNull.Value);

                    bool inserted = cmd.ExecuteNonQuery() > 0;
                    return inserted ? (true, "Register added successfully.") : (false, "Failed to add register.");
                }
            }
        }


        public (bool success, List<string> messages) AddRegisters(List<Register> registers)
        {
            var messages = new List<string>();
            bool allAdded = true;

            foreach (var reg in registers)
            {
                var result = AddRegister(reg);
                if (!result.success) allAdded = false;
                messages.Add($"Register '{reg.Name}': {result.message}");
            }

            return (allAdded, messages);
        }

        public List<Register> GetRegistersByArchitectureId(int architectureId)
        {
            var list = new List<Register>();
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM Register WHERE ArchitectureID=@ArchID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchID", architectureId);
                    using (var reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            list.Add(new Register
                            {
                                RegisterID = Convert.ToInt32(reader["RegisterID"]),
                                Name = reader["Name"].ToString(),
                                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                                RegisterSize = Convert.ToInt32(reader["RegisterSize"]),
                                Action = reader["Action"] == DBNull.Value ? null : reader["Action"].ToString(),

                                // NEW: Map FlagStatus (SQL BIT -> C# bool)
                                FlagStatus = reader["FlagStatus"] != DBNull.Value && Convert.ToBoolean(reader["FlagStatus"]),

                                // NEW: Map RegisterCode (SQL String -> C# string)
                                RegisterCode = reader["RegisterCode"] == DBNull.Value ? null : reader["RegisterCode"].ToString()
                            });
                        }
                    }
                }
            }
            return list;
        }

        

        public (bool success, string message) AddInstruction(Instruction model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                //FIX 1: Changed ArchitectureID to Id in WHERE clause
                int maxInstructions = Convert.ToInt32(new SqlCommand(
                    "SELECT NumberOfInstructions FROM Architecture WHERE ArchitectureID=@ArchID", conn)
                { Parameters = { new SqlParameter("@ArchID", model.ArchitectureID) } }.ExecuteScalar());

                int currentCount = Convert.ToInt32(new SqlCommand(
                    "SELECT COUNT(*) FROM Instruction WHERE ArchitectureID=@ArchID", conn)
                { Parameters = { new SqlParameter("@ArchID", model.ArchitectureID) } }.ExecuteScalar());

                if (currentCount >= maxInstructions)
                    return (false, "Instruction limit reached.");

                // Check for duplicate mnemonic
                using (var mnemonicCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM Instruction WHERE ArchitectureID=@ArchID AND Mnemonics=@Mnemonics", conn))
                {
                    mnemonicCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    mnemonicCmd.Parameters.AddWithValue("@Mnemonics", model.Mnemonics);

                    if ((int)mnemonicCmd.ExecuteScalar() > 0)
                        return (false, "Instruction mnemonic already exists for this architecture.");
                }

                // Check for duplicate opcode
                using (var opcodeCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM Instruction WHERE ArchitectureID=@ArchID AND Opcode=@Opcode", conn))
                {
                    opcodeCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    opcodeCmd.Parameters.AddWithValue("@Opcode", model.Opcode);

                    if ((int)opcodeCmd.ExecuteScalar() > 0)
                        return (false, "Instruction opcode already exists for this architecture.");
                }

                // FIX 2: Removed the single-operand restriction (more flexible)
                if (model.NumberOfOperands < 0 || model.NumberOfOperands > 3)
                    return (false, "Number of operands must be between 0 and 3.");

                // Use > instead of >= to allow the last operand to be a destination
                if (model.DestinationOperand < -1 || model.DestinationOperand > model.NumberOfOperands)
                    return (false, "Invalid destination operand index.");

                if (string.IsNullOrWhiteSpace(model.Mnemonics))
                    return (false, "Mnemonic is required.");

                if (string.IsNullOrWhiteSpace(model.Opcode))
                    return (false, "Opcode is required.");

                if (string.IsNullOrWhiteSpace(model.Action))
                    return (false, "Instruction action (Java code) is required.");

                // UPDATED: Added Operand1, Operand2, and Operand3 to the query
                string insertQuery = @"INSERT INTO Instruction
        (ArchitectureID, Mnemonics, Opcode, NumberOfOperands, DestinationOperand, 
         Action, ClockCycles, InterruptSymbol, OutputRegister, InputRegister,
         Operand1, Operand2, Operand3)
        VALUES 
        (@ArchitectureID, @Mnemonics, @Opcode, @NumberOfOperands, @DestinationOperand,
         @Action, @ClockCycles, @InterruptSymbol, @OutputRegister, @InputRegister,
         @Operand1, @Operand2, @Operand3)";

                using (var cmd = new SqlCommand(insertQuery, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchitectureID", model.ArchitectureID);
                    cmd.Parameters.AddWithValue("@Mnemonics", model.Mnemonics);
                    cmd.Parameters.AddWithValue("@Opcode", model.Opcode);
                    cmd.Parameters.AddWithValue("@NumberOfOperands", model.NumberOfOperands);
                    cmd.Parameters.AddWithValue("@DestinationOperand", model.DestinationOperand);
                    cmd.Parameters.AddWithValue("@Action", model.Action ?? (object)DBNull.Value);
                    cmd.Parameters.AddWithValue("@ClockCycles", model.ClockCycles);

                    // FIX 5: Fixed typo - was @InteruptSymbol, now @InterruptSymbol
                    cmd.Parameters.AddWithValue("@InterruptSymbol", model.InterruptSymbol ?? (object)DBNull.Value);
                    cmd.Parameters.AddWithValue("@OutputRegister", model.OutputRegister ?? (object)DBNull.Value);
                    cmd.Parameters.AddWithValue("@InputRegister", model.InputRegister ?? (object)DBNull.Value);

                    // New Parameters for Operands
                    cmd.Parameters.AddWithValue("@Operand1", model.Operand1 ?? (object)DBNull.Value);
                    cmd.Parameters.AddWithValue("@Operand2", model.Operand2 ?? (object)DBNull.Value);
                    cmd.Parameters.AddWithValue("@Operand3", model.Operand3 ?? (object)DBNull.Value);
                    //cmd.Parameters.AddWithValue("@ClockCycles", model.ClockCycles);


                    bool inserted = cmd.ExecuteNonQuery() > 0;
                    return inserted ? (true, "Instruction added successfully.") : (false, "Failed to add instruction.");
                }
            }
        }


        public (bool success, List<string> messages) AddInstructions(List<Instruction> instructions)
        {
            var messages = new List<string>();
            bool allAdded = true;

            foreach (var ins in instructions)
            {
                var result = AddInstruction(ins);
                if (!result.success) allAdded = false;
                messages.Add($"Instruction '{ins.Mnemonics}': {result.message}");
            }

            return (allAdded, messages);
        }

        public List<Instruction> GetInstructionsByArchitectureId(int architectureId)
        {
            var list = new List<Instruction>();
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM Instruction WHERE ArchitectureID=@ArchID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchID", architectureId);
                    using (var reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            list.Add(new Instruction
                            {
                                InstructionID = Convert.ToInt32(reader["InstructionID"]),
                                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                                Mnemonics = reader["Mnemonics"].ToString(),
                                Opcode = reader["Opcode"].ToString(),
                                NumberOfOperands = Convert.ToInt32(reader["NumberOfOperands"]),
                                DestinationOperand = Convert.ToInt32(reader["DestinationOperand"]),
                                Action = reader["Action"] == DBNull.Value ? null : reader["Action"].ToString(),
                                ClockCycles = Convert.ToInt32(reader["ClockCycles"]),
                                InterruptSymbol = reader["InterruptSymbol"] == DBNull.Value ? null : reader["InterruptSymbol"].ToString(),
                                InputRegister = reader["InputRegister"] == DBNull.Value ? null : reader["InputRegister"].ToString(),
                                OutputRegister = reader["OutputRegister"] == DBNull.Value ? null : reader["OutputRegister"].ToString(),

                                // Added new operand attributes
                                Operand1 = reader["Operand1"] == DBNull.Value ? null : reader["Operand1"].ToString(),
                                Operand2 = reader["Operand2"] == DBNull.Value ? null : reader["Operand2"].ToString(),
                                Operand3 = reader["Operand3"] == DBNull.Value ? null : reader["Operand3"].ToString()
                            });
                        }
                    }
                }
            }
            return list;
        }


        // ---------------- Addressing Modes ----------------
        public (bool success, string message) AddAddressingMode(AddressingModes model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                // Check if Architecture exists
                using (var checkArchCmd = new SqlCommand("SELECT COUNT(*) FROM Architecture WHERE ArchitectureID=@ArchID", conn))
                {
                    checkArchCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    if ((int)checkArchCmd.ExecuteScalar() == 0)
                        return (false, "Architecture not found.");
                }

                // Check for duplicate mode name
                using (var nameCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM AddressingModes WHERE ArchitectureID=@ArchID AND AddressingModeName=@Name", conn))
                {
                    nameCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    nameCmd.Parameters.AddWithValue("@Name", model.AddressingModeName);
                    if ((int)nameCmd.ExecuteScalar() > 0)
                        return (false, "Addressing mode name already exists for this architecture.");
                }

                // Check for duplicate mode code
                using (var codeCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM AddressingModes WHERE ArchitectureID=@ArchID AND AddressingModeCode=@Code", conn))
                {
                    codeCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    codeCmd.Parameters.AddWithValue("@Code", model.AddressingModeCode);
                    if ((int)codeCmd.ExecuteScalar() > 0)
                        return (false, "Addressing mode code already exists for this architecture.");
                }


                // Updated INSERT query to include timestamp columns
                string insertQuery = @"INSERT INTO AddressingModes 
            (ArchitectureID, AddressingModeName, AddressingModeCode, AddressingModeSymbol, CreatedOn, UpdatedOn)
            VALUES (@ArchitectureID, @AddressingModeName, @AddressingModeCode, @AddressingModeSymbol, @CreatedOn, @UpdatedOn)";

                using (var cmd = new SqlCommand(insertQuery, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchitectureID", model.ArchitectureID);
                    cmd.Parameters.AddWithValue("@AddressingModeName", model.AddressingModeName);
                    cmd.Parameters.AddWithValue("@AddressingModeCode", model.AddressingModeCode);
                    cmd.Parameters.AddWithValue("@AddressingModeSymbol", model.AddressingModeSymbol);

                    // Add the current time for the NOT NULL columns
                    DateTime now = DateTime.Now;
                    cmd.Parameters.AddWithValue("@CreatedOn", now);
                    cmd.Parameters.AddWithValue("@UpdatedOn", now);

                    bool inserted = cmd.ExecuteNonQuery() > 0;
                    return inserted ? (true, "Addressing mode added successfully.") : (false, "Failed to add addressing mode.");
                }
            }
        }

        // CREATE - Add multiple addressing modes
        public (bool success, List<string> messages) AddAddressingModes(List<AddressingModes> modes)
        {
            var messages = new List<string>();
            bool allAdded = true;

            foreach (var mode in modes)
            {
                var result = AddAddressingMode(mode);
                if (!result.success) allAdded = false;
                messages.Add($"Mode '{mode.AddressingModeName}': {result.message}");
            }

            return (allAdded, messages);
        }

        // READ - Get all addressing modes for an architecture
        public List<AddressingModes> GetAddressingModesByArchitectureId(int architectureId)
        {
            var list = new List<AddressingModes>();
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM AddressingModes WHERE ArchitectureID=@ArchID ORDER BY AddressingModeName";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchID", architectureId);
                    using (var reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            list.Add(MapReaderToAddressingMode(reader));
                        }
                    }
                }
            }
            return list;
        }

        // READ - Get single addressing mode by ID
        public AddressingModes GetAddressingModeById(int id)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM AddressingModes WHERE AddressingModeID=@ID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ID", id);
                    using (var reader = cmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return MapReaderToAddressingMode(reader);
                        }
                    }
                }
            }
            return null;
        }

        // UPDATE - Update addressing mode
        public (bool success, string message) UpdateAddressingMode(AddressingModes model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                // Check if exists
                using (var checkCmd = new SqlCommand("SELECT COUNT(*) FROM AddressingModes WHERE AddressingModeID=@ID", conn))
                {
                    checkCmd.Parameters.AddWithValue("@ID", model.AddressingModeID);
                    if ((int)checkCmd.ExecuteScalar() == 0)
                        return (false, "Addressing mode not found.");
                }

                // Check for duplicate name (excluding current)
                using (var nameCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM AddressingModes WHERE ArchitectureID=@ArchID AND AddressingModeName=@Name AND AddressingModeID != @ID", conn))
                {
                    nameCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    nameCmd.Parameters.AddWithValue("@Name", model.AddressingModeName);
                    nameCmd.Parameters.AddWithValue("@ID", model.AddressingModeID);
                    if ((int)nameCmd.ExecuteScalar() > 0)
                        return (false, "Addressing mode name already exists for this architecture.");
                }

                // Check for duplicate code (excluding current)
                using (var codeCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM AddressingModes WHERE ArchitectureID=@ArchID AND AddressingModeCode=@Code AND AddressingModeID != @ID", conn))
                {
                    codeCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    codeCmd.Parameters.AddWithValue("@Code", model.AddressingModeCode);
                    codeCmd.Parameters.AddWithValue("@ID", model.AddressingModeID);
                    if ((int)codeCmd.ExecuteScalar() > 0)
                        return (false, "Addressing mode code already exists for this architecture.");
                }

                // Update
                string updateQuery = @"UPDATE AddressingModes SET 
                    AddressingModeName = @AddressingModeName,
                    AddressingModeCode = @AddressingModeCode,
                    AddressingModeSymbol = @AddressingModeSymbol,
                    UpdatedOn = @UpdatedOn
                    WHERE AddressingModeID = @AddressingModeID";

                using (var cmd = new SqlCommand(updateQuery, conn))
                {
                    cmd.Parameters.AddWithValue("@AddressingModeID", model.AddressingModeID);
                    cmd.Parameters.AddWithValue("@AddressingModeName", model.AddressingModeName);
                    cmd.Parameters.AddWithValue("@AddressingModeCode", model.AddressingModeCode);
                    cmd.Parameters.AddWithValue("@AddressingModeSymbol", model.AddressingModeSymbol);
                    cmd.Parameters.AddWithValue("@UpdatedOn", DateTime.Now);

                    bool updated = cmd.ExecuteNonQuery() > 0;
                    return updated ? (true, "Addressing mode updated successfully.") : (false, "Failed to update addressing mode.");
                }
            }
        }

        // DELETE - Delete addressing mode
        public (bool success, string message) DeleteAddressingMode(int id)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                // Check if exists
                using (var checkCmd = new SqlCommand("SELECT COUNT(*) FROM AddressingModes WHERE AddressingModeID=@ID", conn))
                {
                    checkCmd.Parameters.AddWithValue("@ID", id);
                    if ((int)checkCmd.ExecuteScalar() == 0)
                        return (false, "Addressing mode not found.");
                }

                // Delete
                using (var cmd = new SqlCommand("DELETE FROM AddressingModes WHERE AddressingModeID=@ID", conn))
                {
                    cmd.Parameters.AddWithValue("@ID", id);
                    bool deleted = cmd.ExecuteNonQuery() > 0;
                    return deleted ? (true, "Addressing mode deleted successfully.") : (false, "Failed to delete addressing mode.");
                }
            }
        }

        // Helper method to map reader to model
        private AddressingModes MapReaderToAddressingMode(SqlDataReader reader)
        {
            return new AddressingModes
            {
                AddressingModeID = Convert.ToInt32(reader["AddressingModeID"]),
                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                AddressingModeName = reader["AddressingModeName"]?.ToString(),
                AddressingModeCode = reader["AddressingModeCode"]?.ToString(),
                AddressingModeSymbol = reader["AddressingModeSymbol"]?.ToString(),

                // Use a safe check for Dates
                CreatedOn = reader["CreatedOn"] == DBNull.Value ? DateTime.Now : Convert.ToDateTime(reader["CreatedOn"]),
                UpdatedOn = reader["UpdatedOn"] == DBNull.Value ? DateTime.Now : Convert.ToDateTime(reader["UpdatedOn"])
            };
        }

        // ---------------------------------------------- Code Files --------------------------------------------
        public bool SaveCodeFile(CodeFile model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                // Added SavedOn to the column list and GETDATE() to the values
                string query = "INSERT INTO CodeFiles (FileName, ArchitectureID, Code, SavedOn) " +
                               "VALUES (@FileName, @ArchitectureID, @Code, GETDATE())";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@FileName", model.FileName);
                    cmd.Parameters.AddWithValue("@ArchitectureID", model.ArchitectureID);
                    cmd.Parameters.AddWithValue("@Code", model.Code);

                    return cmd.ExecuteNonQuery() > 0;
                }
            }
        }

        public List<CodeFile> GetCodeFiles(int architectureId)
        {
            var list = new List<CodeFile>();
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM CodeFiles WHERE ArchitectureID=@ArchitectureID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchitectureID", architectureId);
                    using (var reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            list.Add(new CodeFile
                            {
                                FileID = Convert.ToInt32(reader["FileID"]),
                                FileName = reader["FileName"].ToString(),
                                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                                Code = reader["Code"].ToString(),
                                SavedOn = Convert.ToDateTime(reader["SavedOn"])
                            });
                        }
                    }
                }
            }
            return list;
        }

        public CodeFile GetCodeFileById(int fileId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT * FROM CodeFiles WHERE FileID=@FileID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@FileID", fileId);
                    using (var reader = cmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new CodeFile
                            {
                                FileID = Convert.ToInt32(reader["FileID"]),
                                FileName = reader["FileName"].ToString(),
                                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                                Code = reader["Code"].ToString(),
                                SavedOn = Convert.ToDateTime(reader["SavedOn"])
                            };
                        }
                    }
                }
            }
            return null;
        }

        //---------------------------------------------Update Architecture------------------------------------

        public bool UpdateArchitecture(int id, Architecture model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = @"UPDATE Architecture SET 
                         Name = @Name, 
                         MemorySize = @MemorySize, 
                         StackSize = @StackSize, 
                         BusSize = @BusSize, 
                         NumberOfRegisters = @NumberOfRegisters, 
                         NumberOfInstructions = @NumberOfInstructions, 
                         UpdatedOn = @UpdatedOn
                         WHERE ArchitectureID = @id";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@id", id);
                    cmd.Parameters.AddWithValue("@Name", model.Name ?? (object)DBNull.Value);
                    cmd.Parameters.AddWithValue("@MemorySize", model.MemorySize);
                    cmd.Parameters.AddWithValue("@StackSize", model.StackSize);
                    cmd.Parameters.AddWithValue("@BusSize", model.BusSize);
                    cmd.Parameters.AddWithValue("@NumberOfRegisters", model.NumberOfRegisters);
                    cmd.Parameters.AddWithValue("@NumberOfInstructions", model.NumberOfInstructions);
                    cmd.Parameters.AddWithValue("@UpdatedOn", DateTime.Now);

                    return cmd.ExecuteNonQuery() > 0;
                }
            }
        }


        public void DeleteAllSubDataByArchitectureId(int id)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                using (var trans = conn.BeginTransaction())
                {
                    try
                    {
                        // We delete in order of dependency: Child-most tables first
                        string deleteQuery = @"
                    -- First, wipe any execution states linked to this architecture's instructions
                    DELETE FROM ExecutionState 
                    WHERE InstructionID IN (SELECT InstructionID FROM Instruction WHERE ArchitectureID = @id);

                    -- Now we can safely wipe the primary sub-data
                    DELETE FROM Instruction WHERE ArchitectureID = @id;
                    DELETE FROM Register WHERE ArchitectureID = @id;
                    DELETE FROM AddressingModes WHERE ArchitectureID = @id;";

                        using (var cmd = new SqlCommand(deleteQuery, conn, trans))
                        {
                            cmd.Parameters.AddWithValue("@id", id);
                            cmd.ExecuteNonQuery();
                        }
                        trans.Commit();
                    }
                    catch (Exception)
                    {
                        trans.Rollback();
                        throw;
                    }
                }
            }
        }

        // ================= REGISTER USER =================
        public (bool success, string message) Register(User model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string checkQuery = "SELECT COUNT(*) FROM Users WHERE Email = @Email";

                using (var checkCmd = new SqlCommand(checkQuery, conn))
                {
                    checkCmd.Parameters.AddWithValue("@Email", model.Email);

                    int exists = (int)checkCmd.ExecuteScalar();

                    if (exists > 0)
                        return (false, "Email already registered.");
                }

                string insertQuery = @"
                    INSERT INTO Users (Email, Password, Role)
                    VALUES (@Email, @Password, @Role)";

                using (var cmd = new SqlCommand(insertQuery, conn))
                {
                    cmd.Parameters.AddWithValue("@Email", model.Email);
                    cmd.Parameters.AddWithValue("@Password", model.Password);
                    cmd.Parameters.AddWithValue("@Role", "User");

                    bool inserted = cmd.ExecuteNonQuery() > 0;

                    return inserted
                        ? (true, "User registered successfully.")
                        : (false, "Failed to register user.");
                }
            }
        }

        // ================= LOGIN USER =================
        public User Login(string email, string password)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string query = @"
                    SELECT * FROM Users
                    WHERE Email = @Email AND Password = @Password";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@Email", email);
                    cmd.Parameters.AddWithValue("@Password", password);

                    using (var reader = cmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new User
                            {
                                UserID = Convert.ToInt32(reader["UserID"]),
                                Email = reader["Email"].ToString(),
                                Role = reader["Role"].ToString(),
                                CreatedOn = Convert.ToDateTime(reader["CreatedOn"])
                            };
                        }
                    }
                }
            }

            return null;
        }

        // ================= GET ALL USERS =================
        public List<User> GetAllUsers()
        {
            var list = new List<User>();

            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string query = "SELECT UserID, Email, Role, CreatedOn FROM Users ORDER BY UserID DESC";

                using (var cmd = new SqlCommand(query, conn))
                using (var reader = cmd.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        list.Add(new User
                        {
                            UserID = Convert.ToInt32(reader["UserID"]),
                            Email = reader["Email"].ToString(),
                            Role = reader["Role"].ToString(),
                            CreatedOn = Convert.ToDateTime(reader["CreatedOn"])
                        });
                    }
                }
            }

            return list;
        }

        // ================= MAKE USER ADMIN =================
        public bool MakeAdmin(int userId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string query = "UPDATE Users SET Role = 'Admin' WHERE UserID = @UserID";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@UserID", userId);

                    return cmd.ExecuteNonQuery() > 0;
                }
            }
        }
        // ================= MAKE ADMIN USER =================
        public bool MakeUser(int userId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string query = "UPDATE Users SET Role = 'User' WHERE UserID = @UserID";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@UserID", userId);

                    return cmd.ExecuteNonQuery() > 0;
                }
            }
        }

        public bool DeleteUser(int userId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string query = "DELETE FROM Users WHERE UserID = @UserID";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@UserID", userId);

                    return cmd.ExecuteNonQuery() > 0;
                }
            }
        }
        public (bool success, string message) ForgotPassword(string email, string password)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                string query = @"
            UPDATE Users
            SET Password = @Password
            WHERE Email = @Email";

                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@Email", email);
                    cmd.Parameters.AddWithValue("@Password", password);

                    int rowsAffected = cmd.ExecuteNonQuery();

                    if (rowsAffected > 0)
                        return (true, "Password updated successfully.");

                    return (false, "User not Registered.Sign Up to Continue.");
                }
            }
        }


        //--------------------------------------------------Delete Architectures-----------------------------------
        public bool DeleteArchitectureCascade(int architectureId)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                // Wrap in a transaction to guarantee data integrity
                using (SqlTransaction transaction = conn.BeginTransaction())
                {
                    try
                    {
                        // 1. Delete dependent CodeFiles records
                        string deleteCodeFiles = "DELETE FROM CodeFiles WHERE ArchitectureID = @ArchID;";
                        using (SqlCommand cmd = new SqlCommand(deleteCodeFiles, conn, transaction))
                        {
                            cmd.Parameters.AddWithValue("@ArchID", architectureId);
                            cmd.ExecuteNonQuery();
                        }

                        // 2. Delete dependent Instruction records
                        string deleteInstructions = "DELETE FROM Instruction WHERE ArchitectureID = @ArchID;";
                        using (SqlCommand cmd = new SqlCommand(deleteInstructions, conn, transaction))
                        {
                            cmd.Parameters.AddWithValue("@ArchID", architectureId);
                            cmd.ExecuteNonQuery();
                        }

                        // 3. Delete dependent AddressingModes records
                        string deleteAddressingModes = "DELETE FROM AddressingModes WHERE ArchitectureID = @ArchID;";
                        using (SqlCommand cmd = new SqlCommand(deleteAddressingModes, conn, transaction))
                        {
                            cmd.Parameters.AddWithValue("@ArchID", architectureId);
                            cmd.ExecuteNonQuery();
                        }

                        // 4. Delete dependent Register records
                        string deleteRegisters = "DELETE FROM Register WHERE ArchitectureID = @ArchID;";
                        using (SqlCommand cmd = new SqlCommand(deleteRegisters, conn, transaction))
                        {
                            cmd.Parameters.AddWithValue("@ArchID", architectureId);
                            cmd.ExecuteNonQuery();
                        }

                        // 5. Finally, delete the parent Architecture record
                        string deleteArchitecture = "DELETE FROM Architecture WHERE ArchitectureID = @ArchID;";
                        using (SqlCommand cmd = new SqlCommand(deleteArchitecture, conn, transaction))
                        {
                            cmd.Parameters.AddWithValue("@ArchID", architectureId);
                            int rowsAffected = cmd.ExecuteNonQuery();

                            if (rowsAffected == 0)
                            {
                                // Architecture ID didn't exist
                                transaction.Rollback();
                                return false;
                            }
                        }

                        // Commit changes only if every single step succeeds
                        transaction.Commit();
                        return true;
                    }
                    catch (Exception ex)
                    {
                        Console.WriteLine($"Error during cascade deletion: {ex.Message}");
                        transaction.Rollback();
                        throw;
                    }
                }
            }
        }


        //--------------------------------------------------------Favorite Architectures-----------------------------
        public bool ToggleFavorite(int userId, int architectureId, bool isFavourite)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = @"
            IF EXISTS (SELECT 1 FROM UserFavorites WHERE UserID = @UserID AND ArchitectureID = @ArchID)
            BEGIN
                UPDATE UserFavorites 
                SET IsFavourite = @IsFavourite 
                WHERE UserID = @UserID AND ArchitectureID = @ArchID;
            END
            ELSE
            BEGIN
                INSERT INTO UserFavorites (UserID, ArchitectureID, IsFavourite) 
                VALUES (@UserID, @ArchID, @IsFavourite);
            END";

                using (SqlCommand cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@UserID", userId);
                    cmd.Parameters.AddWithValue("@ArchID", architectureId);
                    cmd.Parameters.AddWithValue("@IsFavourite", isFavourite);

                    cmd.ExecuteNonQuery();
                    return true; // Return true directly if no exceptions were thrown!
                }
            }
        }

        public List<int> GetUserFavoriteIds(int userId)
        {
            var favoriteIds = new List<int>();
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "SELECT ArchitectureID FROM UserFavorites WHERE UserID = @UserID AND IsFavourite = 1;";

                using (SqlCommand cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@UserID", userId);
                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            favoriteIds.Add(Convert.ToInt32(reader["ArchitectureID"]));
                        }
                    }
                }
            }
            return favoriteIds;
        }
    }
}