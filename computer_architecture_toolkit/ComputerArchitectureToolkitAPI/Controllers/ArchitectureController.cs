using System.Collections.Generic;
using System.Net;
using System.Web.Http;
using ComputerArchitectureAPI.Data.Services;
using ComputerArchitectureAPI.Models;

namespace ComputerArchitectureAPI.Controllers
{

    

    [RoutePrefix("api/architecture")]
    public class ArchitectureController : ApiController
    {
        private readonly ArchitectureService _service = new ArchitectureService();

        //-------------------------------- Architecture --------------------------------

        [HttpPost]
        [Route("add")]
        public IHttpActionResult AddArchitecture([FromBody] Architecture model)
        {
            if (_service.AddArchitecture(model))
                return Ok(new { message = "Architecture added successfully" });

            return Content(HttpStatusCode.BadRequest, new { message = "Failed to add architecture" });
        }

        [HttpGet]
        [Route("all")]
        public IHttpActionResult GetAllArchitectures()
        {
            var list = _service.GetAllArchitectures();
            return Ok(list);
        }

        [HttpGet]
        [Route("{id:int}")]
        public IHttpActionResult GetArchitectureById(int id)
        {
            var arch = _service.GetArchitectureById(id);
            if (arch != null)
                return Ok(arch);

            return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });
        }

        [HttpGet]
        [Route("{id:int}/details")]
        public IHttpActionResult GetArchitectureDetails(int id)
        {
            var architecture = _service.GetArchitectureById(id);
            if (architecture == null)
                return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

            var registers = _service.GetRegistersByArchitectureId(id);
            var instructions = _service.GetInstructionsByArchitectureId(id);
            

            return Ok(new ArchitectureDetailsDTO
            {
                Architecture = architecture,
                Registers = registers,
                Instructions = instructions
            });
        }

        //-------------------------------- Registers --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/register/add")]
        public IHttpActionResult AddRegister(int architectureId, [FromBody] Register model)
        {
            var architecture = _service.GetArchitectureById(architectureId);
            if (architecture == null)
                return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

            model.ArchitectureID = architectureId;
            model.RegisterSize = architecture.BusSize;

            var result = _service.AddRegister(model);

            if (result.success)
                return Ok(new { message = result.message });

            return Content(HttpStatusCode.BadRequest, new { message = result.message });
        }

        [HttpPost]
        [Route("{architectureId:int}/register/addList")]
        public IHttpActionResult AddRegistersList(int architectureId, [FromBody] List<Register> list)
        {
            var architecture = _service.GetArchitectureById(architectureId);
            if (architecture == null)
                return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

            foreach (var reg in list)
            {
                reg.ArchitectureID = architectureId;
                reg.RegisterSize = architecture.BusSize;
            }

            var result = _service.AddRegisters(list);

            if (result.success)
                return Ok(new { message = "All registers added successfully.", details = result.messages });

            return Content(HttpStatusCode.BadRequest, new { message = "Some registers failed to add.", details = result.messages });
        }

        [HttpGet]
        [Route("{architectureId:int}/register/all")]
        public IHttpActionResult GetRegisters(int architectureId)
        {
            var list = _service.GetRegistersByArchitectureId(architectureId);
            return Ok(list);
        }

        //-------------------------------- Instructions --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/instruction/add")]
        public IHttpActionResult AddInstruction(int architectureId, [FromBody] Instruction model)
        {
            model.ArchitectureID = architectureId;

            var result = _service.AddInstruction(model);

            if (result.success)
                return Ok(new { message = result.message });

            return Content(HttpStatusCode.BadRequest, new { message = result.message });
        }

        [HttpPost]
        [Route("{architectureId:int}/instruction/addList")]
        public IHttpActionResult AddInstructionsList(int architectureId, [FromBody] List<Instruction> list)
        {
            foreach (var ins in list)
            {
                ins.ArchitectureID = architectureId;
            }

            var result = _service.AddInstructions(list);

            if (result.success)
                return Ok(new { message = "All instructions added successfully.", details = result.messages });

            return Content(HttpStatusCode.BadRequest, new { message = "Some instructions failed to add.", details = result.messages });
        }


        [HttpGet]
        [Route("{architectureId:int}/instruction/all")]
        public IHttpActionResult GetInstructions(int architectureId)
        {
            var list = _service.GetInstructionsByArchitectureId(architectureId);
            return Ok(list);
        }

        //-------------------------------- Code Files --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/codefile/add")]
        public IHttpActionResult SaveCodeFile(int architectureId, [FromBody] CodeFile model)
        {
            model.ArchitectureID = architectureId;

            if (_service.SaveCodeFile(model))
                return Ok(new { message = "Code file saved successfully" });

            return Content(HttpStatusCode.BadRequest, new { message = "Failed to save code file" });
        }

        [HttpGet]
        [Route("{architectureId:int}/codefile/all")]
        public IHttpActionResult GetCodeFiles(int architectureId)
        {
            var list = _service.GetCodeFiles(architectureId);
            return Ok(list);
        }

        [HttpGet]
        [Route("codefile/{fileId:int}")]
        public IHttpActionResult GetCodeFileById(int fileId)
        {
            var file = _service.GetCodeFileById(fileId);
            if (file != null)
                return Ok(file);

            return Content(HttpStatusCode.NotFound, new { message = "Code file not found" });
        }
    }
}
