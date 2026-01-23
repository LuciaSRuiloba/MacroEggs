////////////*************   Macro **************//////// 
// 
//La imagen proviene de la lupa; es de color RGB.
//Para guardar los resultados en .csv/.xls se añadió esta primera línea, pero puede modificarse si es necesario.
//En esta versión, la selección del umbral está configurada en "Default".
//
//
// --------- Helper functions (non-functional improvements) ----------
function ensureROIManager() {
    if (!isOpen("ROI Manager")) run("ROI Manager...");
}

function endsWithAny(name, extArray) {
    lname = toLowerCase(name);
    for (ii=0; ii<extArray.length; ii++) {
        if (extArray[ii] == "") continue;
        if (endsWith(lname, toLowerCase(extArray[ii]))) return true;
    }
    return false;
}

function closeWindowIfOpen(title) {
    if (isOpen(title)) { selectWindow(title); run("Close"); }
}
// ------------------------------------------------------------------

scripttitle="Cuantificacion semiautomatica de huevos y gotas lipídicas";
version="1.0.6.ES";
versiondate="23/01/2026";
description="<br>  Esta macro permite cuantificar el área, el diámetro máximo y la circularidad de los huevos presentes en todas las imágenes contenidas en la carpeta de origen.<br><br>"
+"Los huevos pueden clasificarse manualmente en tres categorías: enteros, medios y rotos.  <br><br> "
+"La imagen original se guarda en la carpeta de resultados, con los huevos enteros resaltados en azul, los rotos en rojo y los medios en verde.<br><br>"
+"Además, se genera un archivo Excel con los valores de medición de cada huevo y un archivo ZIP que contiene las regiones de interés utilizadas para todas las mediciones, lo que permite revisar los resultados si fuera necesario. <br><br>"
+"Finalmente, la macro ofrece una opción para medir gotas lipídicas seleccionándolas manualmente con la herramienta varita mágica.<br><br>"

  
    showMessage("Optical Microscopy and Image Analysis Unit", "<html>" 
    +"<h1><font size=6 color=LightBlue>MacroEggs</h1>
    +"<h1><font size=3 color=black>ImageJ Script Macro: "+scripttitle+"</h1> "
    +"<h1><font size=3 color=black>Version: "+version+" ("+versiondate+")</h1>"
    +"<h1><font size=3 \b i>"+description+"</h1>"
   // +"<h1><font size=5 color=Blue>Instituto de Investigaciones Marinas CSIC (Vigo)</h1>
   
  
    +"<H2><font size=4>Created by Lucia Sanchez Ruiloba</H2>"	
    +"<h1><font size=4 color=Black><i>Servicio de microscopia y analisis de imagen<br></i></h1>
    +"<h1><font size=4 color=Black><i> Instituto de Investigaciones Marinas CSIC (Vigo)<br></i></h1>
    +"<p1><font size=2>Contact lsanchez@iim.csic.es \n </p1>" 
    +"<P4><font size=2> Available for use/modification/sharing under the "+"<p4><a href=https://opensource.org/licenses/MIT/>MIT License</a><\h4> </P4>"
    +"<h3>   <\h3>" 
   	+"<h1><font size=2> </h1>"  
	+"<h0><font size=5> </h0>"
    +"");

//---------------- INTRO ----------------//   
run("Clear Results");    
// run("Input/Output...", "jpeg=85 gif=-1 file=.csv use use_file save_column save_row");

// Setting up input file directory
dir1 = getDirectory("Elige el directorio donde estan las imagenes paa analizar: ");
list = getFileList(dir1);
files = lengthOf(list);

// Setting up output file directory
getDateAndTime(year, month, week, day, hour, min, sec, msec);
start = getTime();
// NOTE: In ImageJ, 'month' is typically 0-indexed (Jan=0), so '+1' is appropriate here.
resultsDir = dir1+"Results__"+year+"-"+(month+1)+"-"+day+"_at_"+hour+"."+min+"/";
File.makeDirectory(resultsDir);

// ---- Global measurement settings (keeps behavior consistent) ----
run("Set Measurements...", "area feret's shape limit redirect=None decimal=3");

// ----- Parameter dialog (improved) -----
ext = ".tif";         // default single extension; you can input multiple: ".tif,.tiff,.jpg"
area = 90000;         // µm^2 minimum area for eggs
calibratedDefault = true;
wandTol = 15;         // wand tolerance (droplets)
//dropMin = 1000;       // droplet minimum size (area units, if calibrated then µm^2)
//dropMax = 500000;     // droplet maximum size

Dialog.create("Parametros");
Dialog.addMessage("Selecciona tus parametros");
Dialog.addNumber("Area maxima de huevo (µm^2):", area);
Dialog.addString("Extension de archivo(s) (comma-separated):", ext);
Dialog.addCheckbox("Imagen calibrada", calibratedDefault);
Dialog.addNumber("Tolerancia de varita magica (gotas):", wandTol);
//Dialog.addNumber("Droplet size min:", dropMin);
//Dialog.addNumber("Droplet size max:", dropMax);
Dialog.addMessage("(Tipo de archivo: .tif, .tiff, .jpeg, .lsm, .nd2, .lif)");
Dialog.show();

area = Dialog.getNumber();
extInput = Dialog.getString();
calibration = Dialog.getCheckbox();
wandTol = Dialog.getNumber();
//dropMin = Dialog.getNumber();
//dropMax = Dialog.getNumber();

// Parse extensions list, allow multiple, ignore spaces
extList = split(replace(extInput, " ", ""), ",");

// ---------------- MAIN LOOP ----------------
for (q=0; q<files; q++) {

    if (!endsWithAny(list[q], extList)) {
        // Skip non-matching files
        continue;
    }

    open(dir1+list[q]);  // open matching file only
    original = getImageID();
    nombre = getTitle();
    run("Colors...", "foreground=black background=white selection=orange"); 
    
    // If images are not calibrated you can set scale at this moment
    if (calibration==false) {
        run("Set Scale...");
    }
            
    selectImage(original);
        
    // -------- Optional preprocessing for very bright images --------
    Dialog.create("Preprocesamiento");
    Dialog.addMessage("Seleccioa preprocesamiento si es necesario");
     Dialog.addCheckbox("Preprocesamiento", true);
     Dialog.show();
    preprocessing = Dialog.getCheckbox();
        
    if (preprocessing==true) {
        selectImage(original);
        run("Duplicate...", " ");
        mascara = getImageID();
        run("8-bit");
        run("Subtract Background...", "rolling=200 light");
        run("Enhance Contrast...", "saturated=0.15 equalize");
        run("Gaussian Blur...", "sigma=1");
        
        // run("Subtract Background...", "rolling=200 light");
        run("Smooth");
        run("Smooth");
        setAutoThreshold("Default"); // keep Default to preserve intended behavior
        // (Suggestion kept internal) Alternative methods could be exposed if needed.
        run("Convert to Mask");
        run("Options...", "iterations=3 count=4 black do=Open");
        run("Watershed");
        run("Options...", "iterations=1 count=1 black do=Erode");
        run("Analyze Particles...", "size="+area+"-Infinity circularity=0.5-1.00 show=Nothing exclude add");
        ensureROIManager();
        roiManager("Associate", "false");
        roiManager("Centered", "false");
        roiManager("UseNames", "false");
        roiManager("Show All with labels");
        selectImage(mascara);
        close();

        selectImage(original);
        roiManager("Show All with labels");  
        roiManager("Deselect");
        roiManager("Set Color", "blue");
        roiManager("Set Line Width", 3);
    }

    // -------- Automatic ROI selection when no preprocessing --------
    if (preprocessing==false) {
        selectImage(original);
        run("Duplicate...", " ");
        mascara = getImageID();
        run("8-bit");
        run("Subtract Background...", "rolling=200 light");
        run("Smooth");
        run("Smooth");
        setAutoThreshold("Default");
        run("Convert to Mask");
        run("Options...", "iterations=3 count=4 black do=Open");
        run("Watershed");
        run("Options...", "iterations=1 count=1 black do=Erode");
        run("Analyze Particles...", "size="+area+"-Infinity circularity=0.5-1.00 show=Nothing exclude add");
        ensureROIManager();
        roiManager("Associate", "false");
        roiManager("Centered", "false");
        roiManager("UseNames", "false");
        roiManager("Show All with labels");
        selectImage(mascara);
        close();
        
        selectImage(original);
        roiManager("Show All with labels");  
        roiManager("Deselect");
        roiManager("Set Color", "blue");
        roiManager("Set Line Width", 3);
    }

    // Ask whether the selection is OK; if not, allow a guided/manual repetition
    MyChoice = getBoolean("estan bien seleccionados? Si: continua. No: repite seleccion paso a paso."); 
  
    if ( MyChoice == false) {

        do{
        
            roiManager("reset");    // remove previous ROIs as they are not valid
            
            // Repeat image processing to select ROIs for all eggs.    
            selectImage(original);
            run("Duplicate...", " ");
            mascara = getImageID();
            run("8-bit");
            run("Brightness/Contrast...");
            waitForUser("Adjust brightness/contrast if needed");
            // you can apply "Subtract Background..." if the image requires it
            // run("Subtract Background...", "rolling=100 light");
            run("Smooth");
            run("Smooth");
            run("Threshold...");
            waitForUser("Adjust the threshold");
            run("Convert to Mask");
            run("Options...");
            run("Watershed");
            waitForUser("Using the pencil tool (2 points), separate or retouch eggs that remain connected"); 
            run("Options...");
            run("Analyze Particles...", "size="+area+"-Infinity circularity=0.7-1.00 show=Nothing exclude add");
            selectImage(mascara);
            close();

            closeWindowIfOpen("B&C"); // safely close B&C if open
            
            selectImage(original);
            roiManager("Show All with labels");  
            roiManager("Deselect");
            roiManager("Set Color", "blue");
            roiManager("Set Line Width", 3);
            
            MyChoice2 = getBoolean("Is it OK now? Yes: continue. No: repeat process."); 
      
        } while (MyChoice2 == false); // repeat manual process until satisfied

    }

    setTool("freehand");
    setTool("brush");
    waitForUser("Deben estar selecionados todos los huevos que necesites cuantificar, rotos, medios y enteros. Se pueden añadir, modificar o eliminar (add: Shift).");

    // ---------------- Part 2: Egg selection ----------------

    // Create an image with all whole, broken, and half eggs in white; call it 'todos'
    roiManager("Deselect");
    roiManager("Show All without labels");
    roiManager("Set Fill Color", "white");
    run("Flatten");
    run("8-bit");
    setBackgroundColor(0, 0, 0);
    run("Threshold...");
    setThreshold(255, 255);
    // (Optional) For robustness, run("Make Binary") could be used if whites are not exactly 255.
    run("Create Selection");
    run("Clear Outside", "slice");
    todos = getImageID();
    rename("todos");

    // Prepare original view
    selectImage(original);
    roiManager("Show All with labels");
    roiManager("Deselect");
    roiManager("Set Color", "blue");
    roiManager("Set Line Width", 3);

    // Ask about broken eggs
    MyChoiceR = getBoolean("Tienes huevos rotos en la imagen?");  

    if ( MyChoiceR == true) {

        waitForUser("Elimina los rotos de la seleccion (seleciona ROI y suprimir)");
        roiManager("Deselect");
        roiManager("Show All without labels");
        roiManager("Set Fill Color", "white");
        run("Flatten");
        run("8-bit");
        setBackgroundColor(0, 0, 0);
        run("Threshold...");
        setThreshold(255, 255);
        run("Create Selection");
        run("Clear Outside", "slice");
        enterosm = getImageID();
        rename("Enterosm");
        imageCalculator("XOR create", "todos","Enterosm");
        selectImage(todos);
        close();
        selectWindow("Result of todos");
        rotosTitle = nombre + "Rotos";
        rename(rotosTitle);
        rotos = getImageID();

    } else {

        // No broken eggs: name 'todos' as 'Enterosm' for potential half eggs.
        // Workaround kept: create 'rotos' dummy and close it to avoid errors later.
        selectImage(todos);
        enterosm = getImageID();
        rename("Enterosm");
        run("Duplicate...", " ");
        rotos = getImageID();
        selectImage(rotos);
        close();
        rotosTitle = nombre + "Rotos"; // expected title (will not be open in this branch)
    }

    // Now ask about half eggs and prepare 'enteros' / 'medios'
    MyChoiceM = getBoolean("Tienes medios huevos en la imagen?");  
    
    if ( MyChoiceM == true) {

        selectImage(original);
        roiManager("Show All with labels");
        roiManager("Deselect");
        roiManager("Set Color", "blue");
        roiManager("Set Line Width", 3);
        selectImage(original);
        waitForUser("Elimina los medios de la seleccion (seleciona ROI y suprimir)");
        roiManager("Deselect");
        roiManager("Show All without labels");
        roiManager("Set Fill Color", "white");
        run("Flatten");
        run("8-bit");
        setBackgroundColor(0, 0, 0);
        run("Threshold...");
        setThreshold(255, 255);
        run("Create Selection");
        run("Clear Outside", "slice");
        enteros = getImageID();
        rename("Enteros");
        imageCalculator("XOR create", "Enterosm","Enteros");
        selectImage(enterosm);
        close();
        selectWindow("Result of Enterosm");
        mediosTitle = nombre + "medios";
        rename(mediosTitle);
        medios = getImageID();

        // Rename 'enteros' image to sample name so results show it
        selectImage(enteros);
        rename(nombre);

    } else {

        // No half eggs: use 'Enterosm' as 'enteros' and create a dummy 'medios'
        selectImage(enterosm);    
        enteros = getImageID();
        selectImage(enteros);
        rename(nombre);
        run("Duplicate...", " ");
        medios = getImageID();
        selectImage(medios);
        close();
        mediosTitle = nombre + "medios"; // expected title (will not be open in this branch)
    }

    // ---------------- Part 3: Measurements ----------------

    // Measure whole eggs using current ROIs
    run("Clear Results");
    selectImage(enteros); 
    resultados = nombre + "-huevos.xls"; // keep .xls (tab-delimited) to preserve your current workflow
    n = roiManager("count");
        
    for (i=0; i<n; i++) {                    
        selectImage(enteros); 
        roiManager("select", i);
        label = Roi.getName;
        setResult("Imagen", nResults, nombre);
        setResult("Nombre huevo", nResults-1, label);
        setResult("Area", nResults-1, getValue("Area"));
        setResult("Diametro maximo", nResults-1, getValue("Feret"));
        setResult("Diametro minimo", nResults-1, getValue("MinFeret"));
        setResult("Circularidad", nResults-1, getValue("Circ."));
    }
    updateResults();
    
    // Save ROIs of whole eggs
    ROI = nombre + "enteros.zip";
    roiManager("Show All");
    roiManager("Set Color", "blue");
    roiManager("Set Line Width", 3);
    ensureROIManager();
    roiManager("Save", resultsDir+ROI);
    roiManager("reset");      
    selectImage(enteros);
    close();
        
    // Measure broken eggs (if their image exists)
    MyChoiceROTOS = isOpen(rotosTitle);  // check by expected window title
    
    if ( MyChoiceROTOS == true) { 
        selectImage(rotosTitle);
        run("Threshold...");
        setThreshold(255, 255); 
        run("Analyze Particles...", "size="+area+"-Infinity circularity=0-1.00 show=Nothing exclude add"); 
        selectImage(rotosTitle);
        m = roiManager("count");
        for (f=0; f<m; f++) {
            selectImage(rotosTitle);
            roiManager("select", f);
            label = Roi.getName;
            setResult("Imagen", nResults, nombre);
            setResult("Nombre huevo", nResults-1, "roto-"+label);
            setResult("Area", nResults-1, getValue("Area"));
            setResult("Diametro maximo", nResults-1, getValue("Feret"));
            setResult("Diametro minimo", nResults-1, getValue("MinFeret"));
            setResult("Circularidad", nResults-1, getValue("Circ."));
        }
        updateResults();
    
        roiManager("Deselect");
        roiManager("Set Color", "red");
        roiManager("Set Line Width", 3);
        ROIrotos = nombre + "rotos.zip";
        ensureROIManager();
        roiManager("Save", resultsDir+ROIrotos);
        roiManager("reset");
        selectImage(rotosTitle);
        close();

    } else {
        ROIrotos = nombre + "rotos.zip";
    }

    // Measure half eggs (if their image exists)
    MyChoiceMEDIOS = isOpen(mediosTitle);  

    if ( MyChoiceMEDIOS == true) { 
        selectImage(mediosTitle);
        run("Threshold...");
        setThreshold(255, 255); 
        run("Analyze Particles...", "size="+area+"-Infinity circularity=0-1.00 show=Nothing exclude add"); 
        p = roiManager("count");
        for (l=0; l<p; l++) {
            selectImage(mediosTitle);
            roiManager("select", l);
            label = Roi.getName;
            setResult("Imagen", nResults, nombre);
            setResult("Nombre huevo", nResults-1, "medio-"+label);
            setResult("Area", nResults-1, getValue("Area"));
            setResult("Diametro maximo", nResults-1, getValue("Feret"));
            setResult("Diametro minimo", nResults-1, getValue("MinFeret"));
            setResult("Circularidad", nResults-1, getValue("Circ."));
        }
        updateResults();
    
        selectImage(original);
        roiManager("Show All with labels");
        roiManager("Deselect");
        roiManager("Set Color", "green");
        roiManager("Set Line Width", 3);
        ROImedios = nombre + "medios.zip";
        ensureROIManager();
        roiManager("Save", resultsDir+ROImedios);
        roiManager("reset");
        selectImage(mediosTitle);
        close();

    } else {
        ROImedios = nombre + "medios.zip";     
    }
     
    // Save egg results table and annotate image
    selectWindow("Results");
    saveAs("Results", resultsDir+resultados);
    run("Close");

    selectImage(original);
    ensureROIManager();
    roiManager("Open", resultsDir+ROI);
    roiManager("Show All");
    roiManager("Set Color", "blue");
    roiManager("Set Line Width", 3);

    MyChoiceExiste = File.exists(resultsDir+ROIrotos);  
    if ( MyChoiceExiste == true) {
        roiManager("Open", resultsDir+ROIrotos);
        roiManager("Show All with labels");
    }

    MyChoiceExiste2 = File.exists(resultsDir+ROImedios);  
    if ( MyChoiceExiste2 == true) {
        roiManager("Open", resultsDir+ROImedios);
        roiManager("Show All with labels");
    }
    roiManager("Deselect");
    run("Flatten");
    huevos = getImageID();
    medidos = nombre + "-huevos";
    saveAs("tiff", resultsDir+medidos);

    roiManager("reset");
    selectImage(huevos);
    close();

    showMessage("Fin de la rutina de medir huevos");

    // ---------------- Droplet measurement section (optional) ----------------
    MyChoice = getBoolean("Quieres medir la gota lipidica?");  

    if ( MyChoice == true) {

        // Starts by selecting the original image and the ROIs of whole eggs that we had saved
        // Select the droplets to be measured with the wand tool (tolerance configurable)
        run("Set Measurements...", "area shape feret's limit display redirect=None decimal=3");
       selectImage(original);
        run("Wand Tool...", "tolerance="+wandTol+" mode=Legacy");
        setTool("wand");
        ensureROIManager();
        roiManager("Show All with labels");
        // roiManager("update");
        waitForUser("Usando la varita magica selecciona aquellas gotas que quieras medir y añade al ROI Manager pulsando (t)");
        roiManager("Deselect");
        roiManager("Show All without labels");
        roiManager("Set Fill Color", "white");
        run("Flatten");
        run("8-bit");
        setBackgroundColor(0, 0, 0);
        run("Threshold...");
        setThreshold(255, 255);
        // (Optional) run("Make Binary") could be used if white is not exactly 255.
        run("Create Selection");
        run("Clear Outside", "slice");
        gotas = getImageID();
        roiManager("Deselect");
        roiManager("Delete"); 
        ensureROIManager();
        roiManager("Open", resultsDir+ROI);
        selectImage(gotas);
        rename(nombre);
        setThreshold(255, 255);

        n = roiManager("count");
        for (i=0; i<n; i++) {
            selectImage(gotas);
            roiManager("select", i);
            //run("Analyze Particles...", "size="+dropMin+"-"+dropMax+" circularity=0-1.00 display include add");
            run("Analyze Particles...", "size= 0-Infinity circularity=0-1.00 display include add");
        }

        Gotas = nombre + "-gotas.xls";
        saveAs("Results", resultsDir+Gotas);
        selectWindow("Results");
        run("Close");

        selectImage(original);  
        roiManager("Show All with labels");
        roiManager("Set Line Width", 2);
        roiManager("Deselect");
        run("Flatten");
        fotoHYG = getImageID();
        medidos2 = nombre + "HYG";
        saveAs("tiff", resultsDir+medidos2);
        ROI3 = nombre + "HYG.zip";
        ensureROIManager();
        roiManager("Save", resultsDir+ROI3);
        selectWindow("ROI Manager");
        roiManager("Deselect");
        roiManager("Delete"); 
        selectImage(original);
        close();
        selectImage(gotas);
        close();
        showMessage("Rutina de medir gotas terminada. Revisa la imagen HYG.");
        selectImage(fotoHYG);
        close();
        closeWindowIfOpen("ROI Manager");
        closeWindowIfOpen("Threshold");

    } else if ( MyChoice == false) {
        selectImage(original);
        close();
        closeWindowIfOpen("ROI Manager");
        closeWindowIfOpen("Threshold");
    }

} // end for each file

showMessage("Medicion de huevos", "Resultados en: "+ resultsDir);

