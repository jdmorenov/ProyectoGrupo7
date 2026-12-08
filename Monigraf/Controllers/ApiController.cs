using Microsoft.AspNetCore.Authorization; using Microsoft.AspNetCore.Mvc; using ProformaPrint.Data; using ProformaPrint.Repository;
namespace ProformaPrint.Controllers;
[ApiController][Route("api/clientes")][Authorize] public class ApiController(AppRepository repo):ControllerBase {
 [HttpGet("buscar")] public IActionResult Buscar([FromQuery]string? q)=>Ok(repo.Clients(q).Select(c=>new{id=c.ClienteId,nombre=c.RazonSocial,ruc=c.Ruc,contacto=c.Contacto,correo=c.Correo}));
}
