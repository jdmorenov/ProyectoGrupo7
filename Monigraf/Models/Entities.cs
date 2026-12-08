namespace ProformaPrint.Models;
public class Cliente { public int ClienteId {get;set;} public string RazonSocial {get;set;}=""; public string? Ruc {get;set;} public string? Contacto {get;set;} public string? Correo {get;set;} public string? Telefono {get;set;} public string? Direccion {get;set;} }
public class LineaCotizacion { public decimal Cantidad {get;set;}=1; public string Unidad {get;set;}="UND."; public string Descripcion {get;set;}=""; public string? Medida {get;set;} public string? Material {get;set;} public string? Impresion {get;set;} public string? Acabados {get;set;} public decimal PrecioUnitario {get;set;} public decimal TotalLinea => Cantidad*PrecioUnitario; }
public class Cotizacion {
 public int CotizacionId {get;set;} public string Numero {get;set;}=""; public int ClienteId {get;set;} public string RazonSocial {get;set;}="";
 public string? Ruc {get;set;} public string? Contacto {get;set;} public string? Correo {get;set;} public string? DirigidoA {get;set;}
 public DateTime FechaEmision {get;set;}=DateTime.Today; public int ValidezDias {get;set;}=15; public bool IncluyeIgv {get;set;}
 public decimal PorcentajeIgv {get;set;}=18; public string? FormaPago {get;set;}="Al contado"; public string? TiempoEntrega {get;set;}
 public string? Observaciones {get;set;} public string Estado {get;set;}="Enviada"; public string? OrdenCompra {get;set;}
 public DateTime? FechaOrdenCompra {get;set;} public decimal Subtotal {get;set;} public decimal Igv {get;set;} public decimal Total {get;set;}
 public List<LineaCotizacion> Lineas {get;set;}=[new()];
}
public class Factura { public int FacturaId {get;set;} public string Numero {get;set;}=""; public string Cotizacion {get;set;}=""; public string RazonSocial {get;set;}=""; public string OrdenCompra {get;set;}=""; public DateTime FechaEmision {get;set;} public decimal Total {get;set;} public string Estado {get;set;}="Registrada"; }
public class CotizacionForm {
 public int CotizacionId {get;set;} public int ClienteId {get;set;} public DateTime FechaEmision {get;set;}=DateTime.Today; public int ValidezDias {get;set;}=15;
 public bool IncluyeIgv {get;set;} public decimal PorcentajeIgv {get;set;}=18; public string? FormaPago {get;set;} public string? TiempoEntrega {get;set;} public string? DirigidoA {get;set;}
 public string? Observaciones {get;set;} public string Estado {get;set;}="Enviada"; public string? OrdenCompra {get;set;} public DateTime? FechaOrdenCompra {get;set;}
 public List<LineaCotizacion> Lineas {get;set;}=[new()];
}
