REPORT zfi_vendor_master.

CONSTANTS gc_form_tcode TYPE sy-tcode VALUE 'ZFI_VEND_FORM'.
DATA gv_lifnr TYPE lfa1-lifnr.

PARAMETERS p_bukrs TYPE lfb1-bukrs OBLIGATORY
  MATCHCODE OBJECT h_t001.
SELECT-OPTIONS s_lifnr FOR gv_lifnr.

SELECTION-SCREEN BEGIN OF SCREEN 0200.
  PARAMETERS p_fbuk TYPE lfb1-bukrs OBLIGATORY
    MATCHCODE OBJECT h_t001.
  SELECT-OPTIONS s_flifnr FOR gv_lifnr OBLIGATORY NO-EXTENSION.
SELECTION-SCREEN END OF SCREEN 0200.

CLASS lcx_vendor DEFINITION INHERITING FROM cx_static_check FINAL.
  PUBLIC SECTION.
    DATA detail TYPE string READ-ONLY.
    METHODS constructor IMPORTING iv_detail TYPE string.
ENDCLASS.

CLASS lcl_report DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-METHODS run_alv RAISING lcx_vendor cx_salv_error.
    CLASS-METHODS run_form RAISING lcx_vendor.
    CLASS-METHODS vendor_value_help IMPORTING iv_field TYPE help_info-dynprofld.

  PRIVATE SECTION.
    CONSTANTS gc_form TYPE fpname VALUE 'ZFI_VENDOR_MASTER'.
    CONSTANTS gc_cnic_ntn TYPE dfkkbptaxnum-taxtype VALUE 'PK5'.
    CONSTANTS gc_strn TYPE dfkkbptaxnum-taxtype VALUE 'PK4'.

    TYPES ty_vendor_range TYPE RANGE OF lfa1-lifnr.
    TYPES ty_form_tab TYPE STANDARD TABLE OF zsfi_vendor_form WITH EMPTY KEY.
    TYPES: BEGIN OF ty_output,
             lifnr           TYPE lfa1-lifnr,
             vendor_code     TYPE zsfi_vendor_form-vendor_code,
             vendor_name     TYPE zsfi_vendor_form-vendor_name,
             cnic_ntn        TYPE zsfi_vendor_form-cnic_ntn,
             strn            TYPE zsfi_vendor_form-strn,
             mailing_address TYPE zsfi_vendor_form-mailing_address,
             city            TYPE zsfi_vendor_form-city,
             contact_number  TYPE zsfi_vendor_form-contact_number,
             email_address   TYPE zsfi_vendor_form-email_address,
             bank_name       TYPE zsfi_vendor_form-bank_name,
             bank_account    TYPE zsfi_vendor_form-bank_account,
             iban            TYPE zsfi_vendor_form-iban,
             account_title   TYPE zsfi_vendor_form-account_title,
             company_code    TYPE zsfi_vendor_form-company_code,
             print_date      TYPE zsfi_vendor_form-print_date,
             block_text      TYPE zsfi_vendor_form-block_text,
             bank_type       TYPE zsfi_vendor_form-bank_type,
             bank_country    TYPE lfbk-banks,
             bank_key        TYPE lfbk-bankl,
             blocked         TYPE abap_bool,
           END OF ty_output.
    TYPES ty_output_tab TYPE STANDARD TABLE OF ty_output WITH EMPTY KEY.

    TYPES: BEGIN OF ty_source,
             lifnr        TYPE lfa1-lifnr,
             bukrs        TYPE lfb1-bukrs,
             sperr        TYPE lfb1-sperr,
             ktokk        TYPE lfa1-ktokk,
             general_grp  TYPE lfa1-begru,
             company_grp  TYPE lfb1-begru,
             bp_group     TYPE but000-augrp,
             name1        TYPE lfa1-name1,
             name2        TYPE lfa1-name2,
             name3        TYPE lfa1-name3,
             name4        TYPE lfa1-name4,
             adrnr        TYPE lfa1-adrnr,
             stras        TYPE lfa1-stras,
             ort01        TYPE lfa1-ort01,
             pstlz        TYPE lfa1-pstlz,
             regio        TYPE lfa1-regio,
             land1        TYPE lfa1-land1,
             telf1        TYPE lfa1-telf1,
             partner      TYPE but000-partner,
           END OF ty_source.
    TYPES ty_source_tab TYPE STANDARD TABLE OF ty_source WITH EMPTY KEY.

    TYPES: BEGIN OF ty_tax,
             partner  TYPE dfkkbptaxnum-partner,
             taxtype  TYPE dfkkbptaxnum-taxtype,
             taxnum   TYPE dfkkbptaxnum-taxnum,
             taxnumxl TYPE dfkkbptaxnum-taxnumxl,
           END OF ty_tax.
    TYPES ty_tax_tab TYPE HASHED TABLE OF ty_tax WITH UNIQUE KEY partner taxtype.

    TYPES: BEGIN OF ty_bank,
             lifnr      TYPE lfbk-lifnr,
             banks      TYPE lfbk-banks,
             bankl      TYPE lfbk-bankl,
             bankn      TYPE lfbk-bankn,
             bvtyp      TYPE lfbk-bvtyp,
             iban       TYPE tiban-iban,
             banka      TYPE bnka-banka,
             koinh      TYPE lfbk-koinh,
           END OF ty_bank.
    TYPES ty_bank_tab TYPE SORTED TABLE OF ty_bank
      WITH NON-UNIQUE KEY lifnr banks bankl bankn.

    TYPES: BEGIN OF ty_address,
             addrnumber TYPE lfa1-adrnr,
             suppress   TYPE abap_bool,
             mailing    TYPE string,
             city       TYPE adrc-city1,
             phone      TYPE adtel-telnr_long,
             email      TYPE adr6-smtp_addr,
           END OF ty_address.
    TYPES ty_address_cache TYPE HASHED TABLE OF ty_address
      WITH UNIQUE KEY addrnumber.

    CLASS-METHODS read_vendors
      IMPORTING iv_bukrs TYPE lfb1-bukrs
                it_vendors TYPE ty_vendor_range
                iv_single TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rt_output) TYPE ty_output_tab
      RAISING lcx_vendor.
    CLASS-METHODS vendor_display_allowed
      IMPORTING is_vendor TYPE ty_source
      RETURNING VALUE(rv_allowed) TYPE abap_bool.
    CLASS-METHODS read_address
      IMPORTING iv_addrnumber TYPE lfa1-adrnr
                iv_now TYPE adr2-valid_from
      RETURNING VALUE(rs_address) TYPE ty_address.
    CLASS-METHODS tax_value
      IMPORTING it_tax TYPE ty_tax_tab
                iv_partner TYPE but000-partner
                iv_category TYPE dfkkbptaxnum-taxtype
      RETURNING VALUE(rv_value) TYPE bptaxnumxl.
    CLASS-METHODS select_bank
      IMPORTING it_rows TYPE ty_output_tab
      RETURNING VALUE(rv_index) TYPE sytabix
      RAISING lcx_vendor.
    CLASS-METHODS print_forms
      IMPORTING it_vendors TYPE ty_form_tab
      RAISING lcx_vendor.
ENDCLASS.

CLASS lcx_vendor IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    detail = iv_detail.
  ENDMETHOD.
ENDCLASS.

CLASS lcl_report IMPLEMENTATION.
  METHOD vendor_value_help.
    CALL FUNCTION 'F4IF_FIELD_VALUE_REQUEST'
      EXPORTING tabname = 'LFA1' fieldname = 'LIFNR'
                searchhelp = 'KRED' shlpparam = 'LIFNR'
                dynpprog = sy-repid dynpnr = sy-dynnr dynprofield = iv_field
                selection_screen = abap_true
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0.
      MESSAGE 'Vendor search help could not be opened.' TYPE 'S' DISPLAY LIKE 'E'.
    ENDIF.
  ENDMETHOD.

  METHOD vendor_display_allowed.
    AUTHORITY-CHECK OBJECT 'F_LFA1_GRP'
      ID 'ACTVT' FIELD '03' ID 'KTOKK' FIELD is_vendor-ktokk.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    IF is_vendor-general_grp IS NOT INITIAL.
      AUTHORITY-CHECK OBJECT 'F_LFA1_BEK'
        ID 'ACTVT' FIELD '03' ID 'BRGRU' FIELD is_vendor-general_grp.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
    ENDIF.

    IF is_vendor-company_grp IS NOT INITIAL
       AND is_vendor-company_grp <> is_vendor-general_grp.
      AUTHORITY-CHECK OBJECT 'F_LFA1_BEK'
        ID 'ACTVT' FIELD '03' ID 'BRGRU' FIELD is_vendor-company_grp.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
    ENDIF.

    IF is_vendor-bp_group IS NOT INITIAL.
      AUTHORITY-CHECK OBJECT 'B_BUPA_GRP'
        ID 'ACTVT' FIELD '03' ID 'BEGRU' FIELD is_vendor-bp_group.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
    ENDIF.

    rv_allowed = abap_true.
  ENDMETHOD.

  METHOD read_vendors.
    DATA vendors TYPE ty_source_tab.
    DATA banks TYPE ty_bank_tab.
    DATA taxes TYPE ty_tax_tab.
    DATA addresses TYPE ty_address_cache.
    DATA utc_now TYPE timestamp.
    DATA utc_digits TYPE n LENGTH 14.
    DATA now_text TYPE adr2-valid_from.

    AUTHORITY-CHECK OBJECT 'F_LFA1_GEN' ID 'ACTVT' FIELD '03'.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = 'Vendor master display authorization is required.'.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'F_LFA1_BUK'
      ID 'ACTVT' FIELD '03' ID 'BUKRS' FIELD iv_bukrs.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = |Vendor display is not authorized for { iv_bukrs }.|.
    ENDIF.

    SELECT vendor~lifnr, company~bukrs, company~sperr, vendor~ktokk,
           vendor~begru AS general_grp, company~begru AS company_grp,
           bp~augrp AS bp_group,
           vendor~name1, vendor~name2, vendor~name3, vendor~name4,
           vendor~adrnr, vendor~stras, vendor~ort01, vendor~pstlz,
           vendor~regio, vendor~land1, vendor~telf1, bp~partner
      FROM lfa1 AS vendor
      INNER JOIN lfb1 AS company ON company~lifnr = vendor~lifnr
      LEFT OUTER JOIN cvi_vend_link AS link ON link~vendor = vendor~lifnr
      LEFT OUTER JOIN but000 AS bp ON bp~partner_guid = link~partner_guid
      WHERE company~bukrs = @iv_bukrs AND vendor~lifnr IN @it_vendors
      ORDER BY vendor~lifnr
      INTO TABLE @vendors.

    IF vendors IS INITIAL AND iv_single = abap_true.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = |Vendor is not extended to company code { iv_bukrs }.|.
    ENDIF.

    DATA authorized TYPE ty_source_tab.
    LOOP AT vendors INTO DATA(vendor_record).
      IF vendor_display_allowed( vendor_record ) = abap_true.
        APPEND vendor_record TO authorized.
      ENDIF.
    ENDLOOP.
    IF authorized IS INITIAL.
      IF iv_single = abap_true.
        RAISE EXCEPTION TYPE lcx_vendor
          EXPORTING iv_detail = 'Display is not authorized for this vendor.'.
      ENDIF.
      RETURN.
    ENDIF.

    SELECT partner, taxtype, taxnum, taxnumxl
      FROM dfkkbptaxnum
      FOR ALL ENTRIES IN @authorized
      WHERE partner = @authorized-partner
        AND ( taxtype = @gc_cnic_ntn OR taxtype = @gc_strn )
      INTO TABLE @taxes.

    SELECT bank~lifnr, bank~banks, bank~bankl, bank~bankn, bank~bvtyp,
           iban~iban, master~banka, bank~koinh
      FROM lfbk AS bank
      LEFT OUTER JOIN bnka AS master
        ON master~banks = bank~banks AND master~bankl = bank~bankl
      LEFT OUTER JOIN tiban AS iban
        ON iban~banks = bank~banks AND iban~bankl = bank~bankl
       AND iban~bankn = bank~bankn AND iban~bkont = bank~bkont
       AND iban~valid_from <= @sy-datum
      FOR ALL ENTRIES IN @authorized
      WHERE bank~lifnr = @authorized-lifnr
      INTO TABLE @banks.

    GET TIME STAMP FIELD utc_now.
    utc_digits = utc_now.
    now_text = utc_digits.
    DATA(print_date) = |{ sy-datum+6(2) }/{ sy-datum+4(2) }/{ sy-datum(4) }|.

    LOOP AT authorized INTO vendor_record.
      DATA(output) = VALUE ty_output(
        lifnr = vendor_record-lifnr
        vendor_code = |{ vendor_record-lifnr ALPHA = OUT }|
        vendor_name = condense( |{ vendor_record-name1 } { vendor_record-name2 } | &&
                                |{ vendor_record-name3 } { vendor_record-name4 }| )
        cnic_ntn = tax_value( it_tax = taxes iv_partner = vendor_record-partner
                              iv_category = gc_cnic_ntn )
        strn = tax_value( it_tax = taxes iv_partner = vendor_record-partner
                          iv_category = gc_strn )
        company_code = iv_bukrs
        print_date = print_date
        blocked = xsdbool( vendor_record-sperr = 'X' ) ).

      IF output-blocked = abap_true.
        output-block_text = |This vendor is blocked for posting in company code { iv_bukrs }.|.
      ENDIF.

      IF vendor_record-adrnr IS NOT INITIAL.
        READ TABLE addresses WITH TABLE KEY addrnumber = vendor_record-adrnr
          INTO DATA(address).
        IF sy-subrc <> 0.
          address = read_address( iv_addrnumber = vendor_record-adrnr iv_now = now_text ).
          INSERT address INTO TABLE addresses.
        ENDIF.
      ELSE.
        CLEAR address.
      ENDIF.

      IF address-suppress = abap_false.
        output-mailing_address = address-mailing.
        IF output-mailing_address IS INITIAL.
          output-mailing_address = condense( |{ vendor_record-stras } { vendor_record-pstlz } | &&
                                             |{ vendor_record-regio } { vendor_record-land1 }| ).
        ENDIF.
        output-city = COND #( WHEN address-city IS NOT INITIAL THEN address-city
                              ELSE vendor_record-ort01 ).
        output-contact_number = COND #( WHEN address-phone IS NOT INITIAL THEN address-phone
                                        ELSE vendor_record-telf1 ).
        output-email_address = address-email.
      ENDIF.

      DATA(has_bank) = abap_false.
      LOOP AT banks INTO DATA(bank) WHERE lifnr = vendor_record-lifnr.
        has_bank = abap_true.
        output-bank_name = bank-banka.
        " CVI writes an <IBAN> technical number for an IBAN-only account.
        output-bank_account = COND #( WHEN bank-bankn(6) <> '<IBAN>' THEN bank-bankn ).
        output-iban = bank-iban.
        output-account_title = bank-koinh.
        output-bank_type = bank-bvtyp.
        output-bank_country = bank-banks.
        output-bank_key = bank-bankl.
        APPEND output TO rt_output.
      ENDLOOP.
      IF has_bank = abap_false.
        APPEND output TO rt_output.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_address.
    DATA complete TYPE szadr_addr1_complete.
    rs_address-addrnumber = iv_addrnumber.

    CALL FUNCTION 'ADDR_GET_COMPLETE'
      EXPORTING addrnumber = iv_addrnumber iv_current_comm_data = abap_true
      IMPORTING addr1_complete = complete
      EXCEPTIONS address_not_exist = 1 address_blocked = 2 OTHERS = 3.
    CASE sy-subrc.
      WHEN 1.
        RETURN.
      WHEN 2 OR 3.
        rs_address-suppress = abap_true.
        RETURN.
    ENDCASE.

    SELECT street, house_num1, str_suppl1, str_suppl2, str_suppl3,
           location, post_code1, po_box, post_code2, region, country, city1
      FROM adrc
      WHERE addrnumber = @iv_addrnumber AND nation = @space
        AND date_from <= @sy-datum AND date_to >= @sy-datum
      ORDER BY date_from DESCENDING
      INTO @DATA(postal) UP TO 1 ROWS.
      rs_address-city = postal-city1.
      DATA(parts) = VALUE string_table(
        ( condense( |{ postal-street } { postal-house_num1 }| ) )
        ( |{ postal-str_suppl1 }| ) ( |{ postal-str_suppl2 }| )
        ( |{ postal-str_suppl3 }| ) ( |{ postal-location }| )
        ( COND string( WHEN postal-po_box IS NOT INITIAL THEN |P.O. Box { postal-po_box }| ) )
        ( COND string( WHEN postal-po_box IS NOT INITIAL AND postal-post_code2 IS NOT INITIAL
                       THEN |{ postal-post_code2 }| ELSE |{ postal-post_code1 }| ) )
        ( |{ postal-region }| ) ( |{ postal-country }| ) ).
      DELETE parts WHERE table_line IS INITIAL.
      rs_address-mailing = concat_lines_of( table = parts sep = ', ' ).
    ENDSELECT.

    SORT complete-adtel_tab BY adtel-consnumber.
    LOOP AT complete-adtel_tab INTO DATA(phone_row)
      WHERE adtel-flgdefault = abap_true AND adtel-flg_nouse = space.
      DATA(phone) = phone_row-adtel.
      IF ( phone-valid_from IS NOT INITIAL AND phone-valid_from > iv_now ) OR
         ( phone-valid_to IS NOT INITIAL AND phone-valid_to < iv_now ).
        CONTINUE.
      ENDIF.
      rs_address-phone = COND #( WHEN phone-telnr_long IS NOT INITIAL THEN phone-telnr_long
                                 ELSE phone-tel_number ).
      IF rs_address-phone IS NOT INITIAL.
        EXIT.
      ENDIF.
    ENDLOOP.

    DATA(email_count) = 0.
    DATA sole_email TYPE adr6-smtp_addr.
    SORT complete-adsmtp_tab BY adsmtp-consnumber.
    LOOP AT complete-adsmtp_tab INTO DATA(email_row)
      WHERE adsmtp-flg_nouse = space AND adsmtp-smtp_addr <> space.
      DATA(email) = email_row-adsmtp.
      IF ( email-valid_from IS NOT INITIAL AND email-valid_from > iv_now ) OR
         ( email-valid_to IS NOT INITIAL AND email-valid_to < iv_now ).
        CONTINUE.
      ENDIF.
      IF email-flgdefault = abap_true.
        rs_address-email = email-smtp_addr.
        RETURN.
      ENDIF.
      email_count = email_count + 1.
      sole_email = email-smtp_addr.
    ENDLOOP.
    IF email_count = 1.
      rs_address-email = sole_email.
    ENDIF.
  ENDMETHOD.

  METHOD tax_value.
    READ TABLE it_tax WITH TABLE KEY partner = iv_partner taxtype = iv_category
      INTO DATA(tax).
    IF sy-subrc = 0.
      rv_value = COND #( WHEN tax-taxnumxl IS NOT INITIAL THEN tax-taxnumxl
                         ELSE tax-taxnum ).
    ENDIF.
  ENDMETHOD.

  METHOD run_alv.
    TYPES: BEGIN OF ty_heading,
             component TYPE lvc_fname,
             label     TYPE scrtext_l,
             width     TYPE lvc_outlen,
           END OF ty_heading.
    TYPES ty_headings TYPE STANDARD TABLE OF ty_heading WITH EMPTY KEY.

    IF p_bukrs IS INITIAL.
      RAISE EXCEPTION TYPE lcx_vendor EXPORTING iv_detail = 'Enter a company code.'.
    ENDIF.

    DATA(rows) = read_vendors( iv_bukrs = p_bukrs it_vendors = s_lifnr[] ).
    IF rows IS INITIAL.
      MESSAGE 'No displayable vendors match the selection.' TYPE 'S'.
      RETURN.
    ENDIF.

    cl_salv_table=>factory( IMPORTING r_salv_table = DATA(alv)
                            CHANGING t_table = rows ).
    DATA(columns) = alv->get_columns( ).
    alv->get_display_settings( )->set_list_header( 'Vendor Master Data Record in SAP' ).
    alv->get_display_settings( )->set_striped_pattern( abap_true ).
    alv->get_functions( )->set_all( abap_true ).

    DATA(headings) = VALUE ty_headings(
      ( component = 'VENDOR_CODE'     label = 'Vendor Code'               width = 16 )
      ( component = 'VENDOR_NAME'     label = 'Vendor / Beneficiary Name' width = 34 )
      ( component = 'CNIC_NTN'        label = 'CNIC / NTN'                width = 20 )
      ( component = 'STRN'            label = 'STRN'                      width = 18 )
      ( component = 'MAILING_ADDRESS' label = 'Mailing Address'           width = 44 )
      ( component = 'CITY'            label = 'City'                      width = 20 )
      ( component = 'CONTACT_NUMBER'  label = 'Contact Number'            width = 20 )
      ( component = 'EMAIL_ADDRESS'   label = 'Email Address'             width = 36 )
      ( component = 'BANK_NAME'       label = 'Name of Bank'              width = 26 )
      ( component = 'BANK_ACCOUNT'    label = 'Bank Account Number'       width = 20 )
      ( component = 'IBAN'            label = 'IBAN'                      width = 34 )
      ( component = 'ACCOUNT_TITLE'   label = 'Account Title'             width = 28 )
      ( component = 'BLOCKED'         label = 'Blocked for Posting'      width = 21 )
      ( component = 'COMPANY_CODE'    label = 'Company Code'              width = 13 )
      ( component = 'BANK_TYPE'       label = 'Partner Bank Type'         width = 17 )
      ( component = 'BANK_COUNTRY'    label = 'Bank Country'              width = 12 )
      ( component = 'BANK_KEY'        label = 'Bank Key'                  width = 16 ) ).

    LOOP AT headings INTO DATA(heading).
      DATA(position) = sy-tabix.
      DATA(column) = columns->get_column( heading-component ).
      column->set_short_text( CONV scrtext_s( heading-label ) ).
      column->set_medium_text( CONV scrtext_m( heading-label ) ).
      column->set_long_text( heading-label ).
      column->set_output_length( heading-width ).
      columns->set_column_position( columnname = heading-component position = position ).
    ENDLOOP.

    DATA(block_column) = CAST cl_salv_column_table( columns->get_column( 'BLOCKED' ) ).
    block_column->set_cell_type( if_salv_c_cell_type=>checkbox ).

    columns->get_column( 'LIFNR' )->set_technical( abap_true ).
    columns->get_column( 'PRINT_DATE' )->set_technical( abap_true ).
    columns->get_column( 'BLOCK_TEXT' )->set_technical( abap_true ).
    columns->get_column( 'BANK_TYPE' )->set_visible( abap_false ).
    columns->get_column( 'BANK_COUNTRY' )->set_visible( abap_false ).
    columns->get_column( 'BANK_KEY' )->set_visible( abap_false ).
    alv->display( ).
  ENDMETHOD.

  METHOD select_bank.
    IF lines( it_rows ) = 1.
      rv_index = 1.
      RETURN.
    ENDIF.

    TYPES: BEGIN OF ty_choice,
             display_text TYPE c LENGTH 130,
           END OF ty_choice.
    DATA choices TYPE STANDARD TABLE OF ty_choice WITH EMPTY KEY.
    LOOP AT it_rows INTO DATA(row).
      DATA(account_id) = COND string( WHEN row-bank_account IS NOT INITIAL
                                      THEN CONV string( row-bank_account )
                                      ELSE CONV string( row-iban ) ).
      DATA(bank_label) = COND string( WHEN row-bank_name IS NOT INITIAL
                                      THEN CONV string( row-bank_name )
                                      ELSE |{ row-bank_country } { row-bank_key }| ).
      APPEND VALUE #( display_text = |{ sy-tabix }. { account_id }  { bank_label }  ({ row-bank_type })| )
        TO choices.
    ENDLOOP.

    DATA popup_title TYPE c LENGTH 80.
    popup_title = |Select bank account for vendor { it_rows[ 1 ]-vendor_code }|.
    CALL FUNCTION 'POPUP_WITH_TABLE_DISPLAY'
      EXPORTING startpos_col = 5 startpos_row = 3 endpos_col = 115 endpos_row = 18
                titletext = popup_title
      IMPORTING choise = rv_index
      TABLES valuetab = choices
      EXCEPTIONS break_off = 1 OTHERS = 2.
    IF sy-subrc = 1.
      CLEAR rv_index.
      RETURN.
    ENDIF.
    IF sy-subrc <> 0 OR rv_index < 1 OR rv_index > lines( it_rows ).
      RAISE EXCEPTION TYPE lcx_vendor EXPORTING iv_detail = 'Bank selection could not be read.'.
    ENDIF.
  ENDMETHOD.

  METHOD run_form.
    IF sy-batch = abap_true.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = 'The Adobe Form preview runs in SAP GUI dialog.'.
    ENDIF.

    DATA vendor_range TYPE ty_vendor_range.
    vendor_range = s_flifnr[].
    READ TABLE vendor_range INDEX 1 INTO DATA(interval).
    IF p_fbuk IS INITIAL OR lines( vendor_range ) <> 1 OR interval-low IS INITIAL
       OR interval-sign <> 'I' OR ( interval-option <> 'EQ' AND interval-option <> 'BT' ).
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = 'Enter a company code and one Vendor Code From/To range.'.
    ENDIF.
    IF interval-option = 'BT' AND ( interval-high IS INITIAL OR interval-low > interval-high ).
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = 'Vendor Code To must be greater than or equal to Vendor Code From.'.
    ENDIF.

    DATA(rows) = read_vendors( iv_bukrs = p_fbuk it_vendors = vendor_range
                               iv_single = xsdbool( interval-option = 'EQ' OR
                                                    interval-low = interval-high ) ).
    IF rows IS INITIAL.
      MESSAGE 'No displayable vendors match the vendor range and company code.' TYPE 'S'.
      RETURN.
    ENDIF.

    DATA accounts TYPE ty_output_tab.
    DATA form_vendors TYPE ty_form_tab.
    LOOP AT rows INTO DATA(row) GROUP BY row-lifnr ASCENDING INTO DATA(vendor_group).
      CLEAR accounts.
      LOOP AT GROUP vendor_group INTO DATA(account).
        APPEND account TO accounts.
      ENDLOOP.
      DATA(selected_index) = select_bank( accounts ).
      IF selected_index = 0.
        RETURN.
      ENDIF.
      APPEND CORRESPONDING #( accounts[ selected_index ] ) TO form_vendors.
    ENDLOOP.

    print_forms( form_vendors ).
  ENDMETHOD.

  METHOD print_forms.
    DATA form_function TYPE rs38l_fnam.
    DATA output_parameters TYPE sfpoutputparams.
    DATA document_parameters TYPE sfpdocparams.
    DATA print_parameters TYPE pri_params.
    DATA print_parameters_valid TYPE abap_bool.
    DATA form_error TYPE string.

    TRY.
        CALL FUNCTION 'FP_FUNCTION_MODULE_NAME'
          EXPORTING i_name = gc_form
          IMPORTING e_funcname = form_function.
      CATCH cx_fp_api_repository cx_fp_api_usage cx_fp_api_internal INTO DATA(resolve_error).
        RAISE EXCEPTION TYPE lcx_vendor
          EXPORTING iv_detail = |Cannot resolve Adobe Form { gc_form }. { resolve_error->get_text( ) }|.
    ENDTRY.
    IF form_function IS INITIAL.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = |Activate Adobe Form { gc_form } in SFP.|.
    ENDIF.

    output_parameters-device = 'PRINTER'.
    output_parameters-preview = abap_true.
    output_parameters-reqnew = abap_true.
    document_parameters-langu = 'E'.

    CALL FUNCTION 'GET_PRINT_PARAMETERS'
      EXPORTING no_dialog = abap_true
      IMPORTING out_parameters = print_parameters valid = print_parameters_valid
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc = 0 AND print_parameters_valid = abap_true
       AND print_parameters-pdest IS NOT INITIAL.
      output_parameters-dest = print_parameters-pdest.
      output_parameters-nodialog = abap_true.
    ENDIF.

    CALL FUNCTION 'FP_JOB_OPEN'
      CHANGING ie_outputparams = output_parameters
      EXCEPTIONS cancel = 1 usage_error = 2 system_error = 3 internal_error = 4 OTHERS = 5.
    IF sy-subrc = 1.
      RETURN.
    ENDIF.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = |FP_JOB_OPEN failed (RC { sy-subrc }). Check the output device and ADS.|.
    ENDIF.

    LOOP AT it_vendors INTO DATA(form_vendor).
      TRY.
          CALL FUNCTION form_function
            EXPORTING /1bcdwb/docparams = document_parameters is_vendor = form_vendor
            EXCEPTIONS usage_error = 1 system_error = 2 internal_error = 3 OTHERS = 4.
          IF sy-subrc <> 0.
            form_error = |Adobe Form failed for vendor { form_vendor-vendor_code } (RC { sy-subrc }).|.
          ENDIF.
        CATCH cx_sy_dyn_call_error INTO DATA(interface_error).
          form_error = |Vendor { form_vendor-vendor_code }: { interface_error->get_text( ) }|.
      ENDTRY.
      IF form_error IS NOT INITIAL.
        EXIT.
      ENDIF.
    ENDLOOP.

    CALL FUNCTION 'FP_JOB_CLOSE'
      EXCEPTIONS usage_error = 1 system_error = 2 internal_error = 3 OTHERS = 4.
    DATA(close_rc) = sy-subrc.
    IF form_error IS NOT INITIAL.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = |{ form_error } The output may be incomplete.|.
    ENDIF.
    IF close_rc <> 0.
      RAISE EXCEPTION TYPE lcx_vendor
        EXPORTING iv_detail = |FP_JOB_CLOSE failed (RC { close_rc }).|.
    ENDIF.
  ENDMETHOD.
ENDCLASS.

" Vendor bounds use these events. MATCHCODE OBJECT and VALUE-REQUEST cannot coexist.
AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_lifnr-low.
  lcl_report=>vendor_value_help( 'S_LIFNR-LOW' ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_lifnr-high.
  lcl_report=>vendor_value_help( 'S_LIFNR-HIGH' ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_flifnr-low.
  lcl_report=>vendor_value_help( 'S_FLIFNR-LOW' ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_flifnr-high.
  lcl_report=>vendor_value_help( 'S_FLIFNR-HIGH' ).

START-OF-SELECTION.
  TRY.
      IF sy-tcode = gc_form_tcode.
        lcl_report=>run_form( ).
      ELSE.
        lcl_report=>run_alv( ).
      ENDIF.
    CATCH lcx_vendor INTO DATA(report_error).
      MESSAGE report_error->detail TYPE 'S' DISPLAY LIKE 'E'.
    CATCH cx_salv_error INTO DATA(alv_error).
      MESSAGE alv_error->get_text( ) TYPE 'S' DISPLAY LIKE 'E'.
    CATCH cx_sy_open_sql_db.
      MESSAGE 'Vendor master data could not be read. Contact SAP support.' TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
