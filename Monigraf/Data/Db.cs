using Microsoft.Data.SqlClient;
namespace ProformaPrint.Data;
public class Db(IConfiguration config) {
 public SqlConnection Open() { var c=new SqlConnection(config.GetConnectionString("DefaultConnection")); 
        c.Open(); return c; }
}
