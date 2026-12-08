using Microsoft.AspNetCore.Authorization; using Microsoft.AspNetCore.Mvc; using ProformaPrint.Data; using ProformaPrint.Repository; using ProformaPrint.Models;
namespace ProformaPrint.Controllers;
[Authorize] public class ClientesController(AppRepository repo):Controller {
 public IActionResult Index(string? buscar)=>View(repo.Clients(buscar));
 [HttpPost][ValidateAntiForgeryToken] public IActionResult Guardar(Cliente x){if(!ModelState.IsValid)return RedirectToAction("Index"); repo.SaveClient(x); TempData["Ok"]="Cliente guardado."; return RedirectToAction("Index");}
}
