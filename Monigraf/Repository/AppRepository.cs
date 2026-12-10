using System.Data;
using Microsoft.Data.SqlClient;
using ProformaPrint.Models;
using ProformaPrint.Data;

namespace ProformaPrint.Repository;

public class AppRepository(Db db) {
 public (int Id,string Name,string Email,string Hash,string Role)? FindUser(string email) {
  using var c=db.Open(); using var cmd=new SqlCommand("SELECT TOP 1 UsuarioId,Nombre,Correo,PasswordHash,Rol FROM Usuarios WHERE Correo=@e AND Activo=1",c);
  cmd.Parameters.AddWithValue("@e",email); using var r=cmd.ExecuteReader();
  return r.Read()? (r.GetInt32(0),r.GetString(1),r.GetString(2),r.GetString(3),r.GetString(4)):null;
 }

    public List<Cliente> Clients(string? q = null, bool activo = true)
    {
        using var c = db.Open();

        using var cmd = new SqlCommand("dbo.usp_Cliente_Listar", c)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.AddWithValue("@Buscar", (object?)q ?? DBNull.Value);
        cmd.Parameters.AddWithValue("@Activo", activo);

        using var r = cmd.ExecuteReader();

        var a = new List<Cliente>();

        while (r.Read())
        {
            a.Add(new()
            {
                ClienteId = r.GetInt32(0),
                RazonSocial = r.GetString(1),
                Ruc = r.IsDBNull(2) ? null : r.GetString(2),
                Contacto = r.IsDBNull(3) ? null : r.GetString(3),
                Correo = r.IsDBNull(4) ? null : r.GetString(4),
                Telefono = r.IsDBNull(5) ? null : r.GetString(5),
                Direccion = r.IsDBNull(6) ? null : r.GetString(6)
            });
        }

        return a;
    }


    public Cliente? Client(int id)
    {
        using var c = db.Open();

        using var cmd = new SqlCommand(@"
        SELECT ClienteId, RazonSocial, Ruc, Contacto,
               Correo, Telefono, Direccion
        FROM dbo.Clientes
        WHERE ClienteId = @id AND Activo = 1", c);

        cmd.Parameters.AddWithValue("@id", id);

        using var r = cmd.ExecuteReader();

        if (!r.Read())
            return null;

        return new Cliente
        {
            ClienteId = r.GetInt32(0),
            RazonSocial = r.GetString(1),
            Ruc = r.IsDBNull(2) ? null : r.GetString(2),
            Contacto = r.IsDBNull(3) ? null : r.GetString(3),
            Correo = r.IsDBNull(4) ? null : r.GetString(4),
            Telefono = r.IsDBNull(5) ? null : r.GetString(5),
            Direccion = r.IsDBNull(6) ? null : r.GetString(6)
        };
    }
    public void DeactivateClient(int id)
    {
        using var c = db.Open();

        using var cmd = new SqlCommand(
            "dbo.usp_Cliente_Desactivar", c)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.AddWithValue("@ClienteId", id);

        cmd.ExecuteNonQuery();
    }
    public void ReactivateClient(int id)
    {
        using var c = db.Open();

        using var cmd = new SqlCommand("dbo.usp_Cliente_Reactivar", c)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.AddWithValue("@ClienteId", id);
        cmd.ExecuteNonQuery();
    }
    public void SaveClient(Cliente x) { using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Cliente_Guardar",c){CommandType=CommandType.StoredProcedure};
  cmd.Parameters.AddWithValue("@ClienteId",x.ClienteId); cmd.Parameters.AddWithValue("@RazonSocial",x.RazonSocial);
  Add(cmd,"@Ruc",x.Ruc); Add(cmd,"@Contacto",x.Contacto); Add(cmd,"@Correo",x.Correo); Add(cmd,"@Telefono",x.Telefono); Add(cmd,"@Direccion",x.Direccion); cmd.ExecuteNonQuery();
 }
 public List<Cotizacion> Quotes(string? q=null,string? state=null) {
  using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Cotizacion_Listar",c){CommandType=CommandType.StoredProcedure};
  Add(cmd,"@Buscar",q); Add(cmd,"@Estado",state); using var r=cmd.ExecuteReader(); var a=new List<Cotizacion>();
  while(r.Read()) a.Add(new(){CotizacionId=r.GetInt32(0),Numero=r.GetString(1),FechaEmision=r.GetDateTime(2),Estado=r.GetString(3),Subtotal=r.GetDecimal(4),Igv=r.GetDecimal(5),Total=r.GetDecimal(6),RazonSocial=r.GetString(7),Ruc=r.IsDBNull(8)?null:r.GetString(8)});
  return a;
 }
 public Cotizacion? Quote(int id) {
  using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Cotizacion_Obtener",c){CommandType=CommandType.StoredProcedure}; cmd.Parameters.AddWithValue("@CotizacionId",id);
  using var r=cmd.ExecuteReader(); if(!r.Read()) return null;
  var x=new Cotizacion { CotizacionId=id,Numero=r.GetString(r.GetOrdinal("Numero")),ClienteId=r.GetInt32(r.GetOrdinal("ClienteId")),FechaEmision=r.GetDateTime(r.GetOrdinal("FechaEmision")),ValidezDias=r.GetInt32(r.GetOrdinal("ValidezDias")),IncluyeIgv=r.GetBoolean(r.GetOrdinal("IncluyeIgv")),PorcentajeIgv=r.GetDecimal(r.GetOrdinal("PorcentajeIgv")),FormaPago=Str(r,"FormaPago"),TiempoEntrega=Str(r,"TiempoEntrega"),Observaciones=Str(r,"Observaciones"),Estado=r.GetString(r.GetOrdinal("Estado")),OrdenCompra=Str(r,"OrdenCompra"),FechaOrdenCompra=NullableDate(r,"FechaOrdenCompra"),Subtotal=r.GetDecimal(r.GetOrdinal("Subtotal")),Igv=r.GetDecimal(r.GetOrdinal("Igv")),Total=r.GetDecimal(r.GetOrdinal("Total")),RazonSocial=r.GetString(r.GetOrdinal("RazonSocial")),Ruc=Str(r,"Ruc"),Contacto=Str(r,"Contacto"),Correo=Str(r,"Correo"),DirigidoA=Str(r,"DirigidoA"),Lineas=[]};
  r.NextResult(); while(r.Read()) x.Lineas.Add(new(){Cantidad=r.GetDecimal(r.GetOrdinal("Cantidad")),Unidad=r.GetString(r.GetOrdinal("Unidad")),Descripcion=r.GetString(r.GetOrdinal("Descripcion")),Medida=Str(r,"Medida"),Material=Str(r,"Material"),Impresion=Str(r,"Impresion"),Acabados=Str(r,"Acabados"),PrecioUnitario=r.GetDecimal(r.GetOrdinal("PrecioUnitario"))});
  return x;
 }
 public int SaveQuote(CotizacionForm x,int userId) {
  using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Cotizacion_Guardar",c){CommandType=CommandType.StoredProcedure};
  cmd.Parameters.AddWithValue("@CotizacionId",x.CotizacionId); cmd.Parameters.AddWithValue("@ClienteId",x.ClienteId); cmd.Parameters.AddWithValue("@FechaEmision",x.FechaEmision);
  cmd.Parameters.AddWithValue("@ValidezDias",x.ValidezDias); cmd.Parameters.AddWithValue("@IncluyeIgv",x.IncluyeIgv); cmd.Parameters.AddWithValue("@PorcentajeIgv",x.PorcentajeIgv);
  Add(cmd,"@FormaPago",x.FormaPago); Add(cmd,"@TiempoEntrega",x.TiempoEntrega); Add(cmd,"@DirigidoA",x.DirigidoA); Add(cmd,"@Observaciones",x.Observaciones);
  cmd.Parameters.AddWithValue("@UsuarioId",userId); cmd.Parameters.AddWithValue("@Estado",x.Estado); Add(cmd,"@OrdenCompra",x.OrdenCompra);
  cmd.Parameters.AddWithValue("@FechaOrdenCompra",(object?)x.FechaOrdenCompra??DBNull.Value);
  var t=new DataTable(); t.Columns.Add("Cantidad",typeof(decimal)); t.Columns.Add("Unidad",typeof(string)); t.Columns.Add("Descripcion",typeof(string)); t.Columns.Add("Medida",typeof(string)); t.Columns.Add("Material",typeof(string)); t.Columns.Add("Impresion",typeof(string)); t.Columns.Add("Acabados",typeof(string)); t.Columns.Add("PrecioUnitario",typeof(decimal));
  foreach(var l in x.Lineas.Where(z=>!string.IsNullOrWhiteSpace(z.Descripcion))) t.Rows.Add(l.Cantidad,l.Unidad,l.Descripcion,l.Medida??"",l.Material??"",l.Impresion??"",l.Acabados??"",l.PrecioUnitario);
  var p=cmd.Parameters.AddWithValue("@Lineas",t); p.SqlDbType=SqlDbType.Structured; p.TypeName="dbo.DetalleCotizacionType";
  return Convert.ToInt32(cmd.ExecuteScalar());
 }
 public void ChangeState(int id,string state,string? oc=null,DateTime? date=null) { using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Cotizacion_CambiarEstado",c){CommandType=CommandType.StoredProcedure}; cmd.Parameters.AddWithValue("@CotizacionId",id); cmd.Parameters.AddWithValue("@Estado",state); Add(cmd,"@OrdenCompra",oc); cmd.Parameters.AddWithValue("@FechaOrdenCompra",(object?)date??DBNull.Value); cmd.ExecuteNonQuery(); }
 public void GenerateInvoice(int quoteId,string oc,int userId) { using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Factura_Generar",c){CommandType=CommandType.StoredProcedure}; cmd.Parameters.AddWithValue("@CotizacionId",quoteId); cmd.Parameters.AddWithValue("@OrdenCompra",oc); cmd.Parameters.AddWithValue("@FechaEmision",DateTime.Today); cmd.Parameters.AddWithValue("@UsuarioId",userId); cmd.ExecuteNonQuery(); }
 public List<Factura> Invoices(string? q=null) { using var c=db.Open(); using var cmd=new SqlCommand("dbo.usp_Factura_Listar",c){CommandType=CommandType.StoredProcedure}; Add(cmd,"@Buscar",q); using var r=cmd.ExecuteReader(); var a=new List<Factura>(); while(r.Read()) a.Add(new(){FacturaId=r.GetInt32(0),Numero=r.GetString(1),OrdenCompra=r.GetString(2),FechaEmision=r.GetDateTime(3),Total=r.GetDecimal(4),Estado=r.GetString(5),Cotizacion=r.GetString(6),RazonSocial=r.GetString(7)}); return a; }
 static void Add(SqlCommand c,string n,object? v)=>c.Parameters.AddWithValue(n,(object?)v??DBNull.Value);
 static string? Str(SqlDataReader r,string n)=>r.IsDBNull(r.GetOrdinal(n))?null:r.GetString(r.GetOrdinal(n));
 static DateTime? NullableDate(SqlDataReader r,string n)=>r.IsDBNull(r.GetOrdinal(n))?null:r.GetDateTime(r.GetOrdinal(n));
}
