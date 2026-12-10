using System.Security.Claims; 
using Microsoft.AspNetCore.Authorization; 
using Microsoft.AspNetCore.Mvc; 
using ProformaPrint.Data; 
using ProformaPrint.Repository;
namespace ProformaPrint.Controllers;

[Authorize(Roles="Administrador")] public class FacturasController(AppRepository repo):Controller {
 public IActionResult Index(string? buscar){ViewBag.Aprobadas=repo.Quotes(state:"Aprobada"); return View(repo.Invoices(buscar));}
 [HttpPost][ValidateAntiForgeryToken] public IActionResult Generar(int cotizacionId,string ordenCompra){try{repo.GenerateInvoice(cotizacionId,ordenCompra,int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!));TempData["Ok"]="Registro de facturación creado."; }catch(Exception ex){TempData["Error"]=ex.Message;} return RedirectToAction("Index");}
}
