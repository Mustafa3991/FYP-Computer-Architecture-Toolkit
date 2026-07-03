namespace ComputerArchitectureAPI.Models
{
    public class Instruction
    {
        public int InstructionID { get; set; }
        public int ArchitectureID { get; set; }
        public string Mnemonics { get; set; }
        public string Opcode { get; set; }
        public int NumberOfOperands { get; set; }
        public int DestinationOperand { get; set; }
        public string Action { get; set; }
        public int ClockCycles { get; set; }
        public string InterruptSymbol { get; set; }
        public string InputRegister { get; set; }
        public string OutputRegister { get; set; }

        // New Attributes for Operand Types
        public string Operand1 { get; set; }
        public string Operand2 { get; set; }
        public string Operand3 { get; set; }

        //public int ClockCycles { get; set; }
    }
}