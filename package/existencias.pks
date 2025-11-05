create or replace package existencias as

  type r_reporte is record (
    cuenta        pcarticul.cta%type,
    descripcion   util.string_type,
    grupo         util.string_type,
    articulo      pcarticul.cod_art%type,
    linea         pcarticul.linea%type,
    stock         number,
    costo_sol     number,
    costo_dol     number,
    stock_val     number,
    ultima_compra date,
    ultima_venta  date,
    prom_venta    number,
    rango_1       number,
    rango_2       number,
    rango_3       number,
    rango_4       number,
    rango_5       number,
    rango_6       number,
    rango_7       number,
    rango_sm_1    number,
    rango_sm_2    number,
    rango_sm_3    number,
    total         number
  );

  type t_reporte is table of r_reporte index by binary_integer;

  function anticuamiento(
    p_anio           pls_integer
  , p_mes            pls_integer
  , p_moneda         varchar2
  , p_meses_prom_vta pls_integer
  , p_costo          varchar2
  ) return t_reporte;

end existencias;
