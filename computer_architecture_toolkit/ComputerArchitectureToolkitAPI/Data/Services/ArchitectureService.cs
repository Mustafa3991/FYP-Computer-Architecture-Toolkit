using System;
using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using ComputerArchitectureAPI.Models;
using ComputerArchitectureAPI.Data;

namespace ComputerArchitectureAPI.Data.Services
{
    public class ArchitectureService
    {
        //-------------------- Architectures --------------------
        
        public bool AddArchitecture(Architecture model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = @"INSERT INTO Architecture 
                                 (Name, MemorySize, StackSize, BusSize, NumberOfRegisters, NumberOfInstructions) 
                                 VALUES (@Name, @MemorySize, @StackSize, @BusSize, @NumberOfRegisters, @NumberOfInstructions)";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@Name", model.Name);
                    cmd.Parameters.AddWithValue("@MemorySize", model.MemorySize);
                    cmd.Parameters.AddWithValue("@StackSize", model.StackSize);
                    cmd.Parameters.AddWithValue("@BusSize", model.BusSize);
                    cmd.Parameters.AddWithValue("@NumberOfRegisters", model.NumberOfRegisters);
                    cmd.Parameters.AddWithValue("@NumberOfInstructions", model.NumberOfInstructions);
                    return cmd.ExecuteNonQuery() > 0;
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
                            CreatedOn = Convert.ToDateTime(reader["CreatedOn"]),
                            UpdatedOn = Convert.ToDateTime(reader["UpdatedOn"])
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
                string query = "SELECT * FROM Architecture WHERE ArchitectureID = @ID";
                using (var cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ID", id);
                    using (var reader = cmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            return new Architecture
                            {
                                ArchitectureID = Convert.ToInt32(reader["ArchitectureID"]),
                                Name = reader["Name"].ToString(),
                                MemorySize = Convert.ToInt32(reader["MemorySize"]),
                                StackSize = Convert.ToInt32(reader["StackSize"]),
                                BusSize = Convert.ToInt32(reader["BusSize"]),
                                NumberOfRegisters = Convert.ToInt32(reader["NumberOfRegisters"]),
                                NumberOfInstructions = Convert.ToInt32(reader["NumberOfInstructions"]),
                                CreatedOn = Convert.ToDateTime(reader["CreatedOn"]),
                                UpdatedOn = Convert.ToDateTime(reader["UpdatedOn"])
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

                int maxRegisters = 0, busSize = 0;
                using (var archCmd = new SqlCommand("SELECT NumberOfRegisters, BusSize FROM Architecture WHERE ArchitectureID=@ArchID", conn))
                {
                    archCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    using (var reader = archCmd.ExecuteReader())
                    {
                        if (reader.Read())
                        {
                            maxRegisters = Convert.ToInt32(reader["NumberOfRegisters"]);
                            busSize = Convert.ToInt32(reader["BusSize"]);
                        }
                        else
                        {
                            return (false, "Architecture not found.");
                        }
                    }
                }

                model.RegisterSize = busSize;

                using (var nameCmd = new SqlCommand("SELECT COUNT(*) FROM Register WHERE ArchitectureID=@ArchID AND Name=@Name", conn))
                {
                    nameCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    nameCmd.Parameters.AddWithValue("@Name", model.Name);
                    if ((int)nameCmd.ExecuteScalar() > 0)
                        return (false, "Register name already exists.");
                }

                using (var countCmd = new SqlCommand("SELECT COUNT(*) FROM Register WHERE ArchitectureID=@ArchID", conn))
                {
                    countCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    int currentCount = (int)countCmd.ExecuteScalar();
                    if (currentCount >= maxRegisters)
                        return (false, $"Cannot add more than {maxRegisters} registers.");
                }

                model.RegisterCode = Convert.ToString(DateTime.Now.Ticks % 1000, 2).PadLeft(3, '0');

                using (var insertCmd = new SqlCommand(@"INSERT INTO Register (Name, ArchitectureID, RegisterSize, RegisterCode)
                                                        VALUES (@Name, @ArchitectureID, @RegisterSize, @RegisterCode)", conn))
                {
                    insertCmd.Parameters.AddWithValue("@Name", model.Name);
                    insertCmd.Parameters.AddWithValue("@ArchitectureID", model.ArchitectureID);
                    insertCmd.Parameters.AddWithValue("@RegisterSize", model.RegisterSize);
                    insertCmd.Parameters.AddWithValue("@RegisterCode", model.RegisterCode);
                    bool inserted = insertCmd.ExecuteNonQuery() > 0;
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
                                RegisterCode = reader["RegisterCode"].ToString()
                            });
                        }
                    }
                }
            }
            return list;
        }

        //-------------------- Instructions --------------------

        public (bool success, string message) AddInstruction(Instruction model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();

                int maxInstructions = Convert.ToInt32(new SqlCommand(
                    "SELECT NumberOfInstructions FROM Architecture WHERE ArchitectureID=@ArchID", conn)
                { Parameters = { new SqlParameter("@ArchID", model.ArchitectureID) } }.ExecuteScalar());

                int currentCount = Convert.ToInt32(new SqlCommand(
                    "SELECT COUNT(*) FROM Instruction WHERE ArchitectureID=@ArchID", conn)
                { Parameters = { new SqlParameter("@ArchID", model.ArchitectureID) } }.ExecuteScalar());

                if (currentCount >= maxInstructions)
                    return (false, "Instruction limit reached.");

                
                using (var mnemonicCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM Instruction WHERE ArchitectureID=@ArchID AND Mnemonics=@Mnemonics", conn))
                {
                    mnemonicCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    mnemonicCmd.Parameters.AddWithValue("@Mnemonics", model.Mnemonics);

                    if ((int)mnemonicCmd.ExecuteScalar() > 0)
                        return (false, "Instruction mnemonic already exists for this architecture.");
                }

                using (var opcodeCmd = new SqlCommand(
                    "SELECT COUNT(*) FROM Instruction WHERE ArchitectureID=@ArchID AND Opcode=@Opcode", conn))
                {
                    opcodeCmd.Parameters.AddWithValue("@ArchID", model.ArchitectureID);
                    opcodeCmd.Parameters.AddWithValue("@Opcode", model.Opcode);

                    if ((int)opcodeCmd.ExecuteScalar() > 0)
                        return (false, "Instruction opcode already exists for this architecture.");
                }

                if (model.NumberOfOperands != 1)
                    return (false, "Only single-operand instructions are supported.");

                if (string.IsNullOrWhiteSpace(model.Mnemonics))
                    return (false, "Mnemonic is required.");

                if (string.IsNullOrWhiteSpace(model.Action))
                    return (false, "Instruction action (Java code) is required.");

                

                string insertQuery = @"INSERT INTO Instruction
                    (ArchitectureID, Mnemonics, Opcode, Indirect, NumberOfOperands, DestinationOperand, Action)
                    VALUES (@ArchitectureID, @Mnemonics, @Opcode, @Indirect, @NumberOfOperands, @DestinationOperand, @Action)";

                using (var cmd = new SqlCommand(insertQuery, conn))
                {
                    cmd.Parameters.AddWithValue("@ArchitectureID", model.ArchitectureID);
                    cmd.Parameters.AddWithValue("@Mnemonics", model.Mnemonics);
                    cmd.Parameters.AddWithValue("@Opcode", model.Opcode);
                    cmd.Parameters.AddWithValue("@Indirect", model.Indirect);
                    cmd.Parameters.AddWithValue("@NumberOfOperands", model.NumberOfOperands);
                    cmd.Parameters.AddWithValue("@DestinationOperand", model.DestinationOperand);
                    cmd.Parameters.AddWithValue("@Action", model.Action);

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
                                Indirect = Convert.ToBoolean(reader["Indirect"]),
                                NumberOfOperands = Convert.ToInt32(reader["NumberOfOperands"]),
                                DestinationOperand = Convert.ToInt32(reader["DestinationOperand"]),
                                Action = reader["Action"].ToString()
                            });
                        }
                    }
                }
            }
            return list;
        }

        // ---------------- Code Files ----------------
        public bool SaveCodeFile(CodeFile model)
        {
            using (var conn = DbHelper.GetConnection())
            {
                conn.Open();
                string query = "INSERT INTO CodeFiles (FileName, ArchitectureID, Code) VALUES (@FileName, @ArchitectureID, @Code)";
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
    }
}
