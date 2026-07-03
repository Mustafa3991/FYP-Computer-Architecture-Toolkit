using System;
using System.Collections.Generic;
using System.Web.Http;
using ComputerArchitectureAPI.Data.Services;
using ComputerArchitectureAPI.Models;

namespace ComputerArchitectureAPI.Controllers
{
    [RoutePrefix("api/execution")]
    public class ExecutionController : ApiController
    {
        private static ExecutionService executionService;
        private static ArchitectureService architectureService = new ArchitectureService();

        //--------------------------------- Use Architecture ---------------------------------

        [HttpPost]
        [Route("useArchitecture/{architectureId:int}")]
        public IHttpActionResult UseArchitecture(int architectureId)
        {
            var architecture = architectureService.GetArchitectureById(architectureId);
            if (architecture == null)
                return NotFound();

            var registers = architectureService.GetRegistersByArchitectureId(architectureId) ?? new List<Register>();
            var instructions = architectureService.GetInstructionsByArchitectureId(architectureId) ?? new List<Instruction>();

            int memoryRows = architecture.MemorySize > 0 ? architecture.MemorySize : 10;
            int memoryColumns = architecture.MemorySize > 0 ? architecture.MemorySize : 10;
            int stackSize = architecture.StackSize > 0 ? architecture.StackSize : 5;

            try
            {
                executionService = new ExecutionService(
                    architecture.ArchitectureID,
                    memoryRows,
                    memoryColumns,
                    stackSize,
                    registers,
                    instructions
                );
            }
            catch (Exception ex)
            {
                return InternalServerError(new Exception("Failed to initialize execution service: " + ex.Message));
            }

            return Ok(new
            {
                message = "Architecture loaded for execution.",
                ArchitectureName = architecture.Name,
                NumberOfRegisters = registers.Count,
                InstructionCount = instructions.Count
            });
        }



        //--------------------------------- One-Shot Execution ---------------------------------

        [HttpPost]
        [Route("execute/{architectureId:int}")]
        public IHttpActionResult ExecuteProgram(int architectureId, [FromBody] List<string> userCode)
        {
            var architecture = architectureService.GetArchitectureById(architectureId);
            if (architecture == null)
                return NotFound();

            var architectureInstructions = architectureService.GetInstructionsByArchitectureId(architectureId);
            var architectureRegisters = architectureService.GetRegistersByArchitectureId(architectureId);

            var executionServiceInstance = new ExecutionService(
                architectureId,
                architecture.MemorySize,
                architecture.MemorySize,
                architecture.StackSize,
                architectureRegisters,
                architectureInstructions
            );

            var executionResult = executionServiceInstance.ExecuteProgram(
                userCode,
                architectureInstructions,
                architectureRegisters
            );

            if (!executionResult.Success)
                return Content(System.Net.HttpStatusCode.BadRequest, executionResult.Errors);

            return Ok(new
            {
                Registers = executionResult.Registers,
                Memory = executionResult.Memory,
                Stack = executionResult.Stack,
                Flags = executionResult.Flags
            });
        }


        //--------------------------------- Step Forward ---------------------------------

        [HttpPost]
        [Route("stepForward/{architectureId:int}")]
        public IHttpActionResult StepForward(int architectureId)
        {
            var architecture = architectureService.GetArchitectureById(architectureId);
            if (architecture == null)
                return NotFound();

            var instructions = architectureService.GetInstructionsByArchitectureId(architectureId);
            var registers = architectureService.GetRegistersByArchitectureId(architectureId);

            var execServiceInstance = new ExecutionService(
                architecture.ArchitectureID,
                architecture.MemorySize,
                architecture.MemorySize,
                architecture.StackSize,
                registers,
                instructions
            );

            var execResult = execServiceInstance.StepForwardSafe();

            if (!execResult.Success)
                return BadRequest(execResult.ErrorMessage ?? "Error executing instruction.");

            return Ok(new
            {
                Message = "Instruction executed.",
                Registers = execServiceInstance.Registers,
                Memory = execServiceInstance.Memory,
                Stack = execServiceInstance.Stack,
                Flags = execServiceInstance.Flags
            });
        }

        //--------------------------------- Request Models ---------------------------------

        public class ProgramExecutionRequest
        {
            public List<string> UserCode { get; set; }
        }
    }
}
